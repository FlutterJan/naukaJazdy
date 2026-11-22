import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/learning/exam_traps_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Poziom trudności losowania arkusza egzaminacyjnego WORD.
enum ExamDifficultyMode {
  /// Standardowy losowy arkusz WORD.
  standard,

  /// Tryb Stresu Egzaminacyjnego WORD (najtrudniejszy zestaw 32 pytań).
  hardcoreWordStress,
}

/// Trwały magazyn danych wspomagających Tryb Stresu Egzaminacyjnego WORD:
/// - ID pytań, na które kursant odpowiedział w ostatniej sekundzie czasu (`<= 1 s`),
/// - ostatni i najlepszy wynik osiągnięty w trybie `ExamDifficultyMode.hardcoreWordStress`.
abstract final class WordExamStressStore {
  static String lastSecondIdsKey(String licenseCode) =>
      'word_stress_last_second_ids_${licenseCode.trim().toUpperCase()}';

  static String lastResultKey(int licenseIndex) =>
      'word_stress_last_result_kat_$licenseIndex';

  static String bestScoreKey(int licenseIndex) =>
      'word_stress_best_score_kat_$licenseIndex';

  static Set<int> readLastSecondQuestionIds(
    SharedPreferences? prefs,
    String licenseCode,
  ) {
    if (prefs == null) return const <int>{};
    final List<String> raw =
        prefs.getStringList(lastSecondIdsKey(licenseCode)) ?? const <String>[];
    final Set<int> parsed = <int>{};
    for (final item in raw) {
      final int? id = int.tryParse(item.trim());
      if (id != null && id > 0) {
        parsed.add(id);
      }
    }
    return Set<int>.unmodifiable(parsed);
  }

  static Future<void> recordLastSecondAnswer(
    SharedPreferences prefs, {
    required String licenseCode,
    required int questionId,
  }) async {
    if (questionId <= 0) return;
    final Set<int> current = Set<int>.from(
      readLastSecondQuestionIds(prefs, licenseCode),
    );
    if (!current.add(questionId)) return;
    final List<String> serialized = current
        .map((id) => id.toString())
        .toList(growable: false);
    await prefs.setStringList(lastSecondIdsKey(licenseCode), serialized);
  }

  static Future<void> saveHardcoreStressResult(
    SharedPreferences prefs, {
    required int licenseIndex,
    required int score,
    required int maxPoints,
  }) async {
    final int clampedScore = score.clamp(0, maxPoints);
    await prefs.setString(
      lastResultKey(licenseIndex),
      '$clampedScore/$maxPoints',
    );
    final int currentBest = prefs.getInt(bestScoreKey(licenseIndex)) ?? 0;
    if (clampedScore > currentBest) {
      await prefs.setInt(bestScoreKey(licenseIndex), clampedScore);
    }
  }

  static ({int score, int maxPoints})? readHardcoreStressLastResult(
    SharedPreferences? prefs,
    int licenseIndex,
  ) {
    if (prefs == null) return null;
    final String? raw = prefs.getString(lastResultKey(licenseIndex));
    if (raw == null || raw.isEmpty) return null;
    final List<String> parts = raw.split('/');
    if (parts.length != 2) return null;
    final int? score = int.tryParse(parts[0]);
    final int? maxPoints = int.tryParse(parts[1]);
    if (score == null || maxPoints == null || maxPoints <= 0) return null;
    return (score: score, maxPoints: maxPoints);
  }

  static int readHardcoreStressBestScore(
    SharedPreferences? prefs,
    int licenseIndex,
  ) {
    if (prefs == null) return 0;
    return prefs.getInt(bestScoreKey(licenseIndex)) ?? 0;
  }
}

/// Tryb działania symulacji egzaminu WORD.
enum ExamSimulationMode {
  /// Tryb Państwowy (Czysty WORD): wynik i punktacja ujawniane są dopiero po ostatnim pytaniu.
  officialWord,

  /// Tryb Treningowy Egzaminu: po zatwierdzeniu odpowiedzi natychmiast pokazuje zdobyte punkty.
  training,
}

/// Format sesji dostępny w Centrum Egzaminu (`ExamHubScreen`).
enum ExamFormat {
  /// 1. Pełny Egzamin Państwowy WORD (32 pytania / 74 pkt, próg 68 pkt).
  fullWord,

  /// 2. Szybki Sprint Egzaminacyjny (10 pytań / 25 pkt: 6 podstawowych + 4 specjalistyczne).
  sprint,

  /// 3. Egzamin „Nagła Śmierć" (Sudden Death): trwa aż do pierwszego błędu.
  suddenDeath,

  /// 4. Predefiniowane Zestawy Egzaminacyjne 1–40.
  trainingSet,

  /// 5. Egzamin Celowany (Kreator: presety lub wybrane działy/liczba pytań).
  custom,
}

/// Provider przechowujący wybrany tryb symulacji egzaminu (domyślnie `officialWord`).
final examSimulationModeProvider =
    NotifierProvider<ExamSimulationModeNotifier, ExamSimulationMode>(
  ExamSimulationModeNotifier.new,
);

/// Notifier zarządzający trybem symulacji egzaminu (`Tryb Państwowy` vs `Tryb Treningowy`).
class ExamSimulationModeNotifier extends Notifier<ExamSimulationMode> {
  static const String prefsKey = 'exam_simulation_mode';
  SharedPreferences? _prefs;
  bool _startedAsyncLoad = false;

  @override
  ExamSimulationMode build() {
    _prefs = ref.watch(sharedPreferencesProvider);
    if (_prefs != null) {
      return _decode(_prefs!.getString(prefsKey));
    }
    if (!_startedAsyncLoad) {
      _startedAsyncLoad = true;
      _loadAsync();
    }
    return ExamSimulationMode.officialWord;
  }

  Future<void> _loadAsync() async {
    final prefs = await SharedPreferences.getInstance();
    if (!ref.mounted) return;
    _prefs = prefs;
    final decoded = _decode(prefs.getString(prefsKey));
    if (decoded != state) {
      state = decoded;
    }
  }

  Future<void> setMode(ExamSimulationMode mode) async {
    state = mode;
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setString(prefsKey, mode.name);
  }

  /// Odświeża tryb symulacji z podanej instancji [SharedPreferences].
  Future<void> reloadFromPrefs(SharedPreferences prefs) async {
    _prefs = prefs;
    state = _decode(prefs.getString(prefsKey));
  }

  static ExamSimulationMode _decode(String? raw) {
    if (raw == ExamSimulationMode.training.name) {
      return ExamSimulationMode.training;
    }
    return ExamSimulationMode.officialWord;
  }
}

/// Provider udostępniający oficjalny generator arkuszy egzaminacyjnych WORD.
final wordExamGeneratorProvider = Provider<WordExamGenerator>(
  (ref) => WordExamGenerator(
    questionRepository: ref.watch(questionRepositoryProvider),
  ),
);

/// Wygenerowany, niezmienny arkusz egzaminu WORD (pełny 32 pyt. / 74 pkt lub Sprint 10 pyt. / 25 pkt).
@immutable
class WordExamSheet {
  final LicenseCategory category;
  final ExamFormat format;
  final ExamDifficultyMode difficultyMode;

  /// Pytania części podstawowej (Tak/Nie): 20 dla pełnego WORD lub 6 dla Sprintu.
  final List<QuestionModel> basicQuestions;

  /// Pytania części specjalistycznej (A/B/C): 12 dla pełnego WORD lub 4 dla Sprintu.
  final List<QuestionModel> specializedQuestions;

  final DateTime generatedAt;

  const WordExamSheet({
    required this.category,
    this.format = ExamFormat.fullWord,
    this.difficultyMode = ExamDifficultyMode.standard,
    required this.basicQuestions,
    required this.specializedQuestions,
    required this.generatedAt,
  });

  /// Pełna kolejność pytań w arkuszu (najpierw podstawowe, potem specjalistyczne).
  List<QuestionModel> get questions => List<QuestionModel>.unmodifiable(
        <QuestionModel>[...basicQuestions, ...specializedQuestions],
      );

  /// 1-indeksowane numery wierszy `DANE1.csv` (`lp`) wykorzystywane przez `TestQuestion`.
  List<int> get rowIndices =>
      questions.map((q) => q.lp).toList(growable: false);

  /// Unikalne numery ID pytań w arkuszu.
  List<int> get questionIds =>
      questions.map((q) => q.id).toList(growable: false);

  int get totalQuestions => basicQuestions.length + specializedQuestions.length;

  int get basicMaxPoints =>
      basicQuestions.fold<int>(0, (sum, q) => sum + q.points);

  int get specializedMaxPoints =>
      specializedQuestions.fold<int>(0, (sum, q) => sum + q.points);

  int get maxPoints => basicMaxPoints + specializedMaxPoints;

  int get passingScore => format == ExamFormat.sprint
      ? WordExamGenerator.sprintPassingScore
      : WordExamGenerator.passingScore;

  Map<int, int> get basicPointDistribution => _countByPoints(basicQuestions);

  Map<int, int> get specializedPointDistribution =>
      _countByPoints(specializedQuestions);

  /// Sprawdza pełną zgodność arkusza z ustawowym algorytmem losowania WORD:
  /// - dokładnie 32 unikalne pytania dla wybranej kategorii
  /// - 20 pytań podstawowych Tak/Nie (10×3 pkt, 6×2 pkt, 4×1 pkt = 46 pkt)
  /// - 12 pytań specjalistycznych A/B/C (6×3 pkt, 4×2 pkt, 2×1 pkt = 28 pkt)
  /// - łączna pula 74 pkt.
  bool get isStatutoryCompliant => _matchesQuotas(
        expectedTotal: WordExamGenerator.totalQuestionsCount,
        expectedBasic: WordExamGenerator.basicQuestionsCount,
        expectedSpecialized: WordExamGenerator.specializedQuestionsCount,
        expectedMaxPoints: WordExamGenerator.maxPoints,
        basicQuotas: WordExamGenerator.basicPointQuotas,
        specializedQuotas: WordExamGenerator.specializedPointQuotas,
      );

  /// Sprawdza zgodność arkusza Szybkiego Sprintu (10 pytań / 25 pkt: 6 podstawowych + 4 specjalistyczne).
  bool get isSprintCompliant => _matchesQuotas(
        expectedTotal: WordExamGenerator.sprintQuestionsCount,
        expectedBasic: WordExamGenerator.sprintBasicCount,
        expectedSpecialized: WordExamGenerator.sprintSpecializedCount,
        expectedMaxPoints: WordExamGenerator.sprintMaxPoints,
        basicQuotas: WordExamGenerator.sprintBasicPointQuotas,
        specializedQuotas: WordExamGenerator.sprintSpecializedPointQuotas,
      );

  bool _matchesQuotas({
    required int expectedTotal,
    required int expectedBasic,
    required int expectedSpecialized,
    required int expectedMaxPoints,
    required Map<int, int> basicQuotas,
    required Map<int, int> specializedQuotas,
  }) {
    if (totalQuestions != expectedTotal) return false;
    if (basicQuestions.length != expectedBasic) return false;
    if (specializedQuestions.length != expectedSpecialized) return false;
    if (maxPoints != expectedMaxPoints) return false;
    if (questionIds.toSet().length != expectedTotal) return false;
    if (basicQuestions.any((q) => !q.isYesNo)) return false;
    if (specializedQuestions.any((q) => q.isYesNo)) return false;

    final basicCounts = basicPointDistribution;
    for (final entry in basicQuotas.entries) {
      if ((basicCounts[entry.key] ?? 0) != entry.value) return false;
    }

    final specCounts = specializedPointDistribution;
    for (final entry in specializedQuotas.entries) {
      if ((specCounts[entry.key] ?? 0) != entry.value) return false;
    }

    final targetCode = category.code.toUpperCase();
    return questions.every(
      (q) => q.licenseCategories
          .any((c) => c.trim().toUpperCase() == targetCode),
    );
  }

  static Map<int, int> _countByPoints(List<QuestionModel> list) {
    final counts = <int, int>{3: 0, 2: 0, 1: 0};
    for (final q in list) {
      counts[q.points] = (counts[q.points] ?? 0) + 1;
    }
    return Map<int, int>.unmodifiable(counts);
  }
}

/// Generator arkuszy egzaminacyjnych zgodny z oficjalnym rozporządzeniem WORD
/// dla kategorii `A`, `B`, `C`, `D` oraz `T`.
class WordExamGenerator {
  static const int totalQuestionsCount = 32;
  static const int basicQuestionsCount = 20;
  static const int specializedQuestionsCount = 12;
  static const int maxPoints = 74;
  static const int basicMaxPoints = 46;
  static const int specializedMaxPoints = 28;
  static const int passingScore = 68;
  static const int passingPercentage = 92; // ceil(68 / 74 * 100) == 92%
  static const int basicTimeSeconds = 20;
  static const int specializedTimeSeconds = 50;

  static const int sprintQuestionsCount = 10;
  static const int sprintBasicCount = 6;
  static const int sprintSpecializedCount = 4;
  static const int sprintMaxPoints = 25;
  static const int sprintPassingScore = 23; // >= 92%

  /// Rozkład punktów w części podstawowej (20 pytań Tak/Nie = 46 pkt).
  static const Map<int, int> basicPointQuotas = <int, int>{
    3: 10,
    2: 6,
    1: 4,
  };

  /// Rozkład punktów w części specjalistycznej (12 pytań A/B/C = 28 pkt).
  static const Map<int, int> specializedPointQuotas = <int, int>{
    3: 6,
    2: 4,
    1: 2,
  };

  /// Rozkład punktów w Szybkim Sprincie (6 podstawowych = 14 pkt).
  static const Map<int, int> sprintBasicPointQuotas = <int, int>{
    3: 3,
    2: 2,
    1: 1,
  };

  /// Rozkład punktów w Szybkim Sprincie (4 specjalistyczne = 11 pkt).
  static const Map<int, int> sprintSpecializedPointQuotas = <int, int>{
    3: 3,
    2: 1,
  };

  /// Zwraca `true`, jeśli wynik osiąga ustawowy próg zaliczenia (68 / 74 pkt).
  static bool isPassingScore(int score) => score >= passingScore;

  /// Zwraca `true`, jeśli wynik Sprintu osiąga próg zaliczenia (23 / 25 pkt, ≥ 92%).
  static bool isSprintPassingScore(int score) => score >= sprintPassingScore;

  /// Sprawdza zaliczenie zestawu treningowego: ≥ 92% (czyli ≥ 68 / 74 pkt).
  static bool isPercentagePassing({
    required int score,
    int maxPoints = WordExamGenerator.maxPoints,
  }) {
    if (maxPoints == WordExamGenerator.maxPoints) {
      return isPassingScore(score);
    }
    if (maxPoints == sprintMaxPoints) {
      return isSprintPassingScore(score);
    }
    if (maxPoints <= 0) return false;
    return ((score / maxPoints) * 100).round() >= passingPercentage;
  }

  static final WordExamGenerator instance = WordExamGenerator();

  final QuestionRepository _questionRepository;
  final math.Random? _random;

  WordExamGenerator({
    QuestionRepository? questionRepository,
    math.Random? random,
  })  : _questionRepository = questionRepository ?? QuestionRepository.instance,
        _random = random;

  /// Zwraca `true`, jeśli pytanie dotyczy skrzyżowań, pierwszeństwa lub tramwajów.
  static bool isIntersectionOrTramQuestion(QuestionModel question) {
    final String qPl = question.questionText['pl'] ?? '';
    final String text =
        '${question.thematicCategory} $qPl ${question.explanationPl}'
            .toLowerCase();
    return text.contains('skrzyżowan') ||
        text.contains('pierwszeństw') ||
        text.contains('tramwaj') ||
        text.contains('szynow') ||
        text.contains('tory') ||
        text.contains('równorzędn') ||
        text.contains('łaman') ||
        text.contains('rond');
  }

  /// Inicjalizuje bazę pytań (jeśli trzeba) i losuje nowy arkusz WORD
  /// dla wybranej kategorii (`A`, `B`, `C`, `D`, `T`).
  Future<WordExamSheet> generateExam({
    required LicenseCategory category,
    Set<int> excludeQuestionIds = const <int>{},
    bool excludeVideoQuestions = false,
    math.Random? random,
  }) {
    return generateExamWithDifficulty(
      category: category,
      difficultyMode: ExamDifficultyMode.standard,
      excludeQuestionIds: excludeQuestionIds,
      excludeVideoQuestions: excludeVideoQuestions,
      random: random,
    );
  }

  /// Losuje arkusz WORD w trybie `ExamDifficultyMode.hardcoreWordStress`.
  Future<WordExamSheet> generateHardcoreWordStressExam({
    required LicenseCategory category,
    Set<int> excludeQuestionIds = const <int>{},
    bool excludeVideoQuestions = false,
    SharedPreferences? prefs,
    math.Random? random,
  }) {
    return generateExamWithDifficulty(
      category: category,
      difficultyMode: ExamDifficultyMode.hardcoreWordStress,
      excludeQuestionIds: excludeQuestionIds,
      excludeVideoQuestions: excludeVideoQuestions,
      prefs: prefs,
      random: random,
    );
  }

  /// Inicjalizuje bazę pytań (jeśli trzeba) i losuje nowy arkusz WORD
  /// dla wybranej kategorii (`A`, `B`, `C`, `D`, `T`) z określonym trybem trudności.
  Future<WordExamSheet> generateExamWithDifficulty({
    required LicenseCategory category,
    ExamDifficultyMode difficultyMode = ExamDifficultyMode.standard,
    Set<int> excludeQuestionIds = const <int>{},
    Set<int> mistakeOrLastSecondIds = const <int>{},
    Set<int> top100TrapIds = const <int>{},
    bool excludeVideoQuestions = false,
    SharedPreferences? prefs,
    math.Random? random,
  }) async {
    await _questionRepository.ensureInitialized();
    Set<int> resolvedPriorityIds = mistakeOrLastSecondIds;
    if (difficultyMode == ExamDifficultyMode.hardcoreWordStress &&
        resolvedPriorityIds.isEmpty) {
      await ProgressRepository.instance.ensureInitialized(prefs: prefs);
      final SharedPreferences resolvedPrefs =
          prefs ?? await SharedPreferences.getInstance();
      resolvedPriorityIds = _collectStressPriorityIds(
        category: category,
        prefs: resolvedPrefs,
      );
    }
    return generateExamSync(
      category: category,
      difficultyMode: difficultyMode,
      excludeQuestionIds: excludeQuestionIds,
      mistakeOrLastSecondIds: resolvedPriorityIds,
      top100TrapIds: top100TrapIds,
      excludeVideoQuestions: excludeVideoQuestions,
      prefs: prefs,
      random: random,
    );
  }

  /// Wersja przyjmująca kod tekstowy kategorii (np. `'A'`, `'B'`, `'C'`, `'D'`, `'T'`).
  Future<WordExamSheet> generateExamForCode(
    String categoryCode, {
    ExamDifficultyMode difficultyMode = ExamDifficultyMode.standard,
    Set<int> excludeQuestionIds = const <int>{},
    Set<int> mistakeOrLastSecondIds = const <int>{},
    Set<int> top100TrapIds = const <int>{},
    bool excludeVideoQuestions = false,
    SharedPreferences? prefs,
    math.Random? random,
  }) {
    return generateExamWithDifficulty(
      category: LicenseCategory.fromCode(categoryCode),
      difficultyMode: difficultyMode,
      excludeQuestionIds: excludeQuestionIds,
      mistakeOrLastSecondIds: mistakeOrLastSecondIds,
      top100TrapIds: top100TrapIds,
      excludeVideoQuestions: excludeVideoQuestions,
      prefs: prefs,
      random: random,
    );
  }

  /// Synchroniczne losowanie z wczytanego już w pamięci RAM [QuestionRepository].
  WordExamSheet generateExamSync({
    required LicenseCategory category,
    ExamDifficultyMode difficultyMode = ExamDifficultyMode.standard,
    Set<int> excludeQuestionIds = const <int>{},
    Set<int> mistakeOrLastSecondIds = const <int>{},
    Set<int> top100TrapIds = const <int>{},
    bool excludeVideoQuestions = false,
    SharedPreferences? prefs,
    math.Random? random,
  }) {
    final pool = _questionRepository.getAllQuestionsForLicense(category.code);
    final Set<int> resolvedPriorityIds =
        difficultyMode == ExamDifficultyMode.hardcoreWordStress &&
                mistakeOrLastSecondIds.isEmpty
            ? _collectStressPriorityIds(category: category, prefs: prefs)
            : mistakeOrLastSecondIds;
    return generateFromPool(
      pool,
      category: category,
      difficultyMode: difficultyMode,
      excludeQuestionIds: excludeQuestionIds,
      mistakeOrLastSecondIds: resolvedPriorityIds,
      top100TrapIds: top100TrapIds,
      excludeVideoQuestions: excludeVideoQuestions,
      random: random,
    );
  }

  Set<int> _collectStressPriorityIds({
    required LicenseCategory category,
    SharedPreferences? prefs,
  }) {
    final Set<int> ids = <int>{};
    if (ProgressRepository.instance.isInitialized) {
      final Map<int, QuestionProgress> progress =
          ProgressRepository.instance.getProgressMapForLicense(category.code);
      for (final entry in progress.entries) {
        final QuestionProgress item = entry.value;
        if (item.mistakeCount > 0 ||
            item.status == QuestionStatus.wrong ||
            item.masteryLevel == MasteryLevel.hardMistake) {
          ids.add(entry.key);
        }
      }
    }
    ids.addAll(
      WordExamStressStore.readLastSecondQuestionIds(prefs, category.code),
    );
    return ids;
  }

  /// Losuje Szybki Sprint Egzaminacyjny (10 pytań / 25 pkt: 6 podstawowych + 4 specjalistyczne).
  Future<WordExamSheet> generateSprintExam({
    required LicenseCategory category,
    Set<int> excludeQuestionIds = const <int>{},
    bool excludeVideoQuestions = false,
    math.Random? random,
  }) async {
    await _questionRepository.ensureInitialized();
    return generateSprintExamSync(
      category: category,
      excludeQuestionIds: excludeQuestionIds,
      excludeVideoQuestions: excludeVideoQuestions,
      random: random,
    );
  }

  /// Synchroniczne losowanie Szybkiego Sprintu z załadowanej bazy [QuestionRepository].
  WordExamSheet generateSprintExamSync({
    required LicenseCategory category,
    Set<int> excludeQuestionIds = const <int>{},
    bool excludeVideoQuestions = false,
    math.Random? random,
  }) {
    final pool = _questionRepository.getAllQuestionsForLicense(category.code);
    return generateSprintFromPool(
      pool,
      category: category,
      excludeQuestionIds: excludeQuestionIds,
      excludeVideoQuestions: excludeVideoQuestions,
      random: random,
    );
  }

  /// Losuje potasowaną talię pytań dla trybu „Nagła Śmierć" (Sudden Death).
  Future<List<int>> generateSuddenDeathRowIndices({
    required LicenseCategory category,
    bool excludeVideoQuestions = false,
    math.Random? random,
  }) async {
    await _questionRepository.ensureInitialized();
    return generateSuddenDeathRowIndicesSync(
      category: category,
      excludeVideoQuestions: excludeVideoQuestions,
      random: random,
    );
  }

  /// Synchroniczne generowanie potasowanej talii pytań dla trybu „Nagła Śmierć".
  List<int> generateSuddenDeathRowIndicesSync({
    required LicenseCategory category,
    bool excludeVideoQuestions = false,
    math.Random? random,
  }) {
    final pool = _questionRepository.getAllQuestionsForLicense(category.code);
    return generateSuddenDeathFromPool(
      pool,
      category: category,
      excludeVideoQuestions: excludeVideoQuestions,
      random: random,
    );
  }

  /// Zwraca potasowaną listę wierszy `lp` dla trybu „Nagła Śmierć" (trwa do pierwszego błędu).
  List<int> generateSuddenDeathFromPool(
    List<QuestionModel> pool, {
    required LicenseCategory category,
    bool filterByCategory = true,
    bool excludeVideoQuestions = false,
    math.Random? random,
  }) {
    final rng = random ?? _random ?? math.Random();
    final targetCode = category.code.toUpperCase();
    final candidates = pool.where((q) {
      if (q.lp <= 0) return false;
      if (excludeVideoQuestions && q.mediaType == MediaType.video) {
        return false;
      }
      if (!filterByCategory) return true;
      return q.licenseCategories.any(
        (c) => c.trim().toUpperCase() == targetCode,
      );
    }).toList();
    candidates.shuffle(rng);
    return List<int>.unmodifiable(candidates.map((q) => q.lp));
  }

  /// Czysta funkcja losująca pełny arkusz WORD (32 pyt. / 74 pkt).
  WordExamSheet generateFromPool(
    List<QuestionModel> pool, {
    required LicenseCategory category,
    ExamDifficultyMode difficultyMode = ExamDifficultyMode.standard,
    bool filterByCategory = true,
    Set<int> excludeQuestionIds = const <int>{},
    Set<int> mistakeOrLastSecondIds = const <int>{},
    Set<int> top100TrapIds = const <int>{},
    bool excludeVideoQuestions = false,
    math.Random? random,
    DateTime? generatedAt,
  }) {
    return _generateWithQuotas(
      pool,
      category: category,
      format: ExamFormat.fullWord,
      difficultyMode: difficultyMode,
      basicQuotas: basicPointQuotas,
      basicTargetCount: basicQuestionsCount,
      specializedQuotas: specializedPointQuotas,
      specializedTargetCount: specializedQuestionsCount,
      totalTargetCount: totalQuestionsCount,
      filterByCategory: filterByCategory,
      excludeQuestionIds: excludeQuestionIds,
      mistakeOrLastSecondIds: mistakeOrLastSecondIds,
      top100TrapIds: top100TrapIds,
      excludeVideoQuestions: excludeVideoQuestions,
      random: random,
      generatedAt: generatedAt,
    );
  }

  /// Czysta funkcja losująca Szybki Sprint (10 pytań / 25 pkt: 6 podstawowych + 4 specjalistyczne).
  WordExamSheet generateSprintFromPool(
    List<QuestionModel> pool, {
    required LicenseCategory category,
    bool filterByCategory = true,
    Set<int> excludeQuestionIds = const <int>{},
    bool excludeVideoQuestions = false,
    math.Random? random,
    DateTime? generatedAt,
  }) {
    return _generateWithQuotas(
      pool,
      category: category,
      format: ExamFormat.sprint,
      difficultyMode: ExamDifficultyMode.standard,
      basicQuotas: sprintBasicPointQuotas,
      basicTargetCount: sprintBasicCount,
      specializedQuotas: sprintSpecializedPointQuotas,
      specializedTargetCount: sprintSpecializedCount,
      totalTargetCount: sprintQuestionsCount,
      filterByCategory: filterByCategory,
      excludeQuestionIds: excludeQuestionIds,
      mistakeOrLastSecondIds: const <int>{},
      top100TrapIds: const <int>{},
      excludeVideoQuestions: excludeVideoQuestions,
      random: random,
      generatedAt: generatedAt,
    );
  }

  WordExamSheet _generateWithQuotas(
    List<QuestionModel> pool, {
    required LicenseCategory category,
    required ExamFormat format,
    required ExamDifficultyMode difficultyMode,
    required Map<int, int> basicQuotas,
    required int basicTargetCount,
    required Map<int, int> specializedQuotas,
    required int specializedTargetCount,
    required int totalTargetCount,
    required bool filterByCategory,
    required Set<int> excludeQuestionIds,
    required Set<int> mistakeOrLastSecondIds,
    required Set<int> top100TrapIds,
    required bool excludeVideoQuestions,
    math.Random? random,
    DateTime? generatedAt,
  }) {
    final rng = random ?? _random ?? math.Random();
    final targetCode = category.code.toUpperCase();

    final valid = pool.where((q) {
      if (q.lp <= 0) return false;
      if (excludeVideoQuestions && q.mediaType == MediaType.video) {
        return false;
      }
      if (!filterByCategory) return true;
      return q.licenseCategories.any(
        (c) => c.trim().toUpperCase() == targetCode,
      );
    }).toList(growable: false);

    if (valid.isEmpty) {
      return WordExamSheet(
        category: category,
        format: format,
        difficultyMode: difficultyMode,
        basicQuestions: const <QuestionModel>[],
        specializedQuestions: const <QuestionModel>[],
        generatedAt: generatedAt ?? DateTime.now(),
      );
    }

    final Set<int> resolvedTrapIds =
        difficultyMode == ExamDifficultyMode.hardcoreWordStress
            ? (top100TrapIds.isNotEmpty
                ? top100TrapIds
                : selectTop100ExamTraps(valid)
                    .map((e) => e.question.id)
                    .toSet())
            : const <int>{};

    final usedIds = <int>{};

    final basicPool = List<QuestionModel>.from(valid.where((q) => q.isYesNo))
      ..shuffle(rng);
    if (difficultyMode == ExamDifficultyMode.hardcoreWordStress) {
      _prioritizeForHardcoreStress(
        basicPool,
        mistakeOrLastSecondIds: mistakeOrLastSecondIds,
        top100TrapIds: resolvedTrapIds,
      );
    }
    final basicSelected = _selectPartQuestions(
      candidates: basicPool,
      quotas: basicQuotas,
      targetCount: basicTargetCount,
      usedIds: usedIds,
      excludeIds: difficultyMode == ExamDifficultyMode.hardcoreWordStress
          ? const <int>{}
          : excludeQuestionIds,
      rng: rng,
    );

    final specializedPool =
        List<QuestionModel>.from(valid.where((q) => !q.isYesNo))..shuffle(rng);
    if (difficultyMode == ExamDifficultyMode.hardcoreWordStress) {
      _prioritizeForHardcoreStress(
        specializedPool,
        mistakeOrLastSecondIds: mistakeOrLastSecondIds,
        top100TrapIds: resolvedTrapIds,
      );
    }
    final specializedSelected = _selectPartQuestions(
      candidates: specializedPool,
      quotas: specializedQuotas,
      targetCount: specializedTargetCount,
      usedIds: usedIds,
      excludeIds: difficultyMode == ExamDifficultyMode.hardcoreWordStress
          ? const <int>{}
          : excludeQuestionIds,
      rng: rng,
    );

    // Awaryjne uzupełnienie wyłącznie dla bardzo małych sztucznych pul testowych.
    final int targetTotal = math.min(totalTargetCount, valid.length);
    if (basicSelected.length + specializedSelected.length < targetTotal) {
      final remainingPool = List<QuestionModel>.from(valid)..shuffle(rng);
      if (difficultyMode == ExamDifficultyMode.hardcoreWordStress) {
        _prioritizeForHardcoreStress(
          remainingPool,
          mistakeOrLastSecondIds: mistakeOrLastSecondIds,
          top100TrapIds: resolvedTrapIds,
        );
      }
      for (final q in remainingPool) {
        if (basicSelected.length + specializedSelected.length >= targetTotal) {
          break;
        }
        if (!usedIds.add(q.id)) continue;
        if (q.isYesNo) {
          basicSelected.add(q);
        } else {
          specializedSelected.add(q);
        }
      }
    }

    return WordExamSheet(
      category: category,
      format: format,
      difficultyMode: difficultyMode,
      basicQuestions: List<QuestionModel>.unmodifiable(basicSelected),
      specializedQuestions:
          List<QuestionModel>.unmodifiable(specializedSelected),
      generatedAt: generatedAt ?? DateTime.now(),
    );
  }

  /// Sortuje stabilnie kandydatów dla trybu `ExamDifficultyMode.hardcoreWordStress`:
  /// 0 = błędy z przeszłości lub odpowiedź w ostatniej sekundzie,
  /// 1 = Top 100 Pułapek WORD lub skrzyżowania/tramwaje,
  /// 2 = pozostałe pytania.
  static void _prioritizeForHardcoreStress(
    List<QuestionModel> pool, {
    required Set<int> mistakeOrLastSecondIds,
    required Set<int> top100TrapIds,
  }) {
    int rankFor(QuestionModel q) {
      if (mistakeOrLastSecondIds.contains(q.id)) return 0;
      if (top100TrapIds.contains(q.id) || isIntersectionOrTramQuestion(q)) {
        return 1;
      }
      return 2;
    }

    pool.sort((a, b) => rankFor(a).compareTo(rankFor(b)));
  }

  List<QuestionModel> _selectPartQuestions({
    required List<QuestionModel> candidates,
    required Map<int, int> quotas,
    required int targetCount,
    required Set<int> usedIds,
    required Set<int> excludeIds,
    required math.Random rng,
  }) {
    final selected = <QuestionModel>[];

    for (final entry in quotas.entries) {
      final int points = entry.key;
      final int needed = entry.value;
      int picked = 0;

      // Krok 1: preferuj pytania spoza ostatnio rozwiązywanego arkusza.
      if (excludeIds.isNotEmpty) {
        for (final q in candidates) {
          if (picked >= needed) break;
          if (q.points == points &&
              !excludeIds.contains(q.id) &&
              usedIds.add(q.id)) {
            selected.add(q);
            picked++;
          }
        }
      }

      // Krok 2: jeśli zabrakło pytań po wykluczeniu, dopełnij z tej samej wagi punktowej.
      for (final q in candidates) {
        if (picked >= needed) break;
        if (q.points == points && usedIds.add(q.id)) {
          selected.add(q);
          picked++;
        }
      }
    }

    // Krok 3 (tylko dla zdegradowanych małych pul): uzupełnij brakujące sloty w tej części.
    if (selected.length < targetCount) {
      for (final q in candidates) {
        if (selected.length >= targetCount) break;
        if (usedIds.add(q.id)) {
          selected.add(q);
        }
      }
    }

    // Wymieszaj kolejność wag punktowych (3/2/1 pkt) wewnątrz części jak na prawdziwym WORD.
    selected.shuffle(rng);
    return selected;
  }
}
