import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Status odpowiedzi użytkownika na pojedyncze pytanie w danej kategorii prawa jazdy.
enum QuestionStatus {
  unseen,
  correct,
  wrong;

  static QuestionStatus fromString(String? value) {
    return switch (value) {
      'correct' => QuestionStatus.correct,
      'wrong' => QuestionStatus.wrong,
      _ => QuestionStatus.unseen,
    };
  }
}

/// Poziom opanowania pytania w systemie powtórek SuperMemo SM-2.
enum MasteryLevel {
  newQuestion,
  learning,
  hardMistake,
  mastered;

  static MasteryLevel fromString(String? value) {
    return switch (value) {
      'newQuestion' => MasteryLevel.newQuestion,
      'learning' => MasteryLevel.learning,
      'hardMistake' => MasteryLevel.hardMistake,
      'mastered' => MasteryLevel.mastered,
      _ => MasteryLevel.newQuestion,
    };
  }
}

/// Niezmienny stan parametrów SuperMemo SM-2 dla pojedynczego pytania.
@immutable
class SpacedRepetitionState {
  static const double initialEaseFactor = 2.5;
  static const double minEaseFactor = 1.3;
  static const int masteryRepetitionsThreshold = 3;
  static const List<int> defaultIntervalsDays = <int>[1, 3, 7, 14];

  final int repetitions;
  final double easeFactor;
  final int intervalDays;
  final DateTime nextReviewDate;
  final MasteryLevel masteryLevel;

  const SpacedRepetitionState({
    required this.repetitions,
    required this.easeFactor,
    required this.intervalDays,
    required this.nextReviewDate,
    required this.masteryLevel,
  });

  /// Tworzy początkowy stan SM-2 dla nowego pytania na dzień [today].
  factory SpacedRepetitionState.initial({DateTime? now}) {
    final DateTime ref = now ?? DateTime.now();
    return SpacedRepetitionState(
      repetitions: 0,
      easeFactor: initialEaseFactor,
      intervalDays: 0,
      nextReviewDate: DateTime(ref.year, ref.month, ref.day),
      masteryLevel: MasteryLevel.newQuestion,
    );
  }

  /// Oblicza kolejny stan SM-2 po odpowiedzi użytkownika (`isCorrect` lub opcjonalnie `quality` 0..5).
  SpacedRepetitionState evaluateAnswer({
    required bool isCorrect,
    DateTime? now,
    int? quality,
  }) {
    final DateTime ref = now ?? DateTime.now();
    final DateTime today = DateTime(ref.year, ref.month, ref.day);
    final int resolvedQuality = (quality ?? (isCorrect ? 4 : 2)).clamp(0, 5);
    final int qDiff = 5 - resolvedQuality;
    final double efDelta = 0.1 - qDiff * (0.08 + qDiff * 0.02);
    final double rawNextEf = easeFactor + efDelta;
    final double nextEaseFactor = math.max(
      minEaseFactor,
      double.parse(rawNextEf.toStringAsFixed(4)),
    );

    if (!isCorrect) {
      return SpacedRepetitionState(
        repetitions: 0,
        easeFactor: nextEaseFactor,
        intervalDays: 0,
        nextReviewDate: today,
        masteryLevel: MasteryLevel.hardMistake,
      );
    }

    final int nextRepetitions = repetitions + 1;
    final int nextIntervalDays = switch (nextRepetitions) {
      1 => 1,
      2 => 3,
      3 => 7,
      4 => 14,
      _ => (math.max(14, intervalDays) * nextEaseFactor).round().clamp(14, 180),
    };

    final MasteryLevel nextMastery =
        nextRepetitions >= masteryRepetitionsThreshold
            ? MasteryLevel.mastered
            : MasteryLevel.learning;

    return SpacedRepetitionState(
      repetitions: nextRepetitions,
      easeFactor: nextEaseFactor,
      intervalDays: nextIntervalDays,
      nextReviewDate: today.add(Duration(days: nextIntervalDays)),
      masteryLevel: nextMastery,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SpacedRepetitionState &&
        other.repetitions == repetitions &&
        other.easeFactor == easeFactor &&
        other.intervalDays == intervalDays &&
        other.nextReviewDate == nextReviewDate &&
        other.masteryLevel == masteryLevel;
  }

  @override
  int get hashCode => Object.hash(
        repetitions,
        easeFactor,
        intervalDays,
        nextReviewDate,
        masteryLevel,
      );

  @override
  String toString() =>
      'SpacedRepetitionState(reps: $repetitions, ef: $easeFactor, interval: ${intervalDays}d, next: ${nextReviewDate.toIso8601String()}, mastery: ${masteryLevel.name})';
}

/// Niezmienny model postępu użytkownika dla pojedynczego pytania.
@immutable
class QuestionProgress {
  final int questionId;
  final QuestionStatus status;
  final DateTime? lastAnsweredAt;
  final int mistakeCount;
  final bool isFavorite;
  final int repetitions;
  final double easeFactor;
  final int intervalDays;
  final DateTime? nextReviewDate;
  final MasteryLevel masteryLevel;

  const QuestionProgress({
    required this.questionId,
    this.status = QuestionStatus.unseen,
    this.lastAnsweredAt,
    this.mistakeCount = 0,
    this.isFavorite = false,
    this.repetitions = 0,
    this.easeFactor = SpacedRepetitionState.initialEaseFactor,
    this.intervalDays = 0,
    this.nextReviewDate,
    this.masteryLevel = MasteryLevel.newQuestion,
  });

  /// Tworzy domyślny stan dla pytania, na które jeszcze nie udzielono odpowiedzi.
  const QuestionProgress.unseen(this.questionId)
      : status = QuestionStatus.unseen,
        lastAnsweredAt = null,
        mistakeCount = 0,
        isFavorite = false,
        repetitions = 0,
        easeFactor = SpacedRepetitionState.initialEaseFactor,
        intervalDays = 0,
        nextReviewDate = null,
        masteryLevel = MasteryLevel.newQuestion;

  /// Czy użytkownik udzielił już przynajmniej jednej odpowiedzi (poprawnej lub błędnej).
  bool get isAnswered =>
      status == QuestionStatus.correct || status == QuestionStatus.wrong;

  /// Zwraca nie-nullowy stan parametrów SM-2 przypisany do tego pytania.
  SpacedRepetitionState toSm2State({DateTime? fallbackNow}) {
    final DateTime ref = nextReviewDate ??
        lastAnsweredAt ??
        fallbackNow ??
        DateTime.now();
    return SpacedRepetitionState(
      repetitions: repetitions,
      easeFactor: easeFactor,
      intervalDays: intervalDays,
      nextReviewDate: DateTime(ref.year, ref.month, ref.day),
      masteryLevel: masteryLevel,
    );
  }

  QuestionProgress copyWith({
    int? questionId,
    QuestionStatus? status,
    DateTime? lastAnsweredAt,
    bool clearLastAnsweredAt = false,
    int? mistakeCount,
    bool? isFavorite,
    int? repetitions,
    double? easeFactor,
    int? intervalDays,
    DateTime? nextReviewDate,
    bool clearNextReviewDate = false,
    MasteryLevel? masteryLevel,
  }) {
    return QuestionProgress(
      questionId: questionId ?? this.questionId,
      status: status ?? this.status,
      lastAnsweredAt: clearLastAnsweredAt
          ? null
          : (lastAnsweredAt ?? this.lastAnsweredAt),
      mistakeCount: mistakeCount ?? this.mistakeCount,
      isFavorite: isFavorite ?? this.isFavorite,
      repetitions: repetitions ?? this.repetitions,
      easeFactor: easeFactor ?? this.easeFactor,
      intervalDays: intervalDays ?? this.intervalDays,
      nextReviewDate: clearNextReviewDate
          ? null
          : (nextReviewDate ?? this.nextReviewDate),
      masteryLevel: masteryLevel ?? this.masteryLevel,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'questionId': questionId,
      'status': status.name,
      if (lastAnsweredAt != null)
        'lastAnsweredAt': lastAnsweredAt!.toIso8601String(),
      'mistakeCount': mistakeCount,
      'isFavorite': isFavorite,
      'repetitions': repetitions,
      'easeFactor': easeFactor,
      'intervalDays': intervalDays,
      if (nextReviewDate != null)
        'nextReviewDate': nextReviewDate!.toIso8601String(),
      'masteryLevel': masteryLevel.name,
    };
  }

  factory QuestionProgress.fromJson(Map<String, dynamic> json) {
    final int rawId = (json['questionId'] as num?)?.toInt() ?? 0;
    final int rawMistakes = (json['mistakeCount'] as num?)?.toInt() ?? 0;
    final String? rawDate = json['lastAnsweredAt'] as String?;
    final DateTime? lastAnsweredAt =
        rawDate != null ? DateTime.tryParse(rawDate) : null;
    final QuestionStatus status =
        QuestionStatus.fromString(json['status'] as String?);

    final bool hasSm2Fields = json.containsKey('masteryLevel') ||
        json.containsKey('repetitions') ||
        json.containsKey('easeFactor');

    if (hasSm2Fields) {
      final int reps = ((json['repetitions'] as num?)?.toInt() ?? 0).clamp(0, 9999);
      final double ef = math.max(
        SpacedRepetitionState.minEaseFactor,
        (json['easeFactor'] as num?)?.toDouble() ??
            SpacedRepetitionState.initialEaseFactor,
      );
      final int interval =
          ((json['intervalDays'] as num?)?.toInt() ?? 0).clamp(0, 3650);
      final String? rawNextReview = json['nextReviewDate'] as String?;
      final DateTime? nextReviewDate =
          rawNextReview != null ? DateTime.tryParse(rawNextReview) : null;
      final MasteryLevel mastery = json['masteryLevel'] != null
          ? MasteryLevel.fromString(json['masteryLevel'] as String?)
          : _inferMastery(status: status, repetitions: reps);

      return QuestionProgress(
        questionId: rawId,
        status: status,
        lastAnsweredAt: lastAnsweredAt,
        mistakeCount: rawMistakes < 0 ? 0 : rawMistakes,
        isFavorite: json['isFavorite'] as bool? ?? false,
        repetitions: reps,
        easeFactor: ef,
        intervalDays: interval,
        nextReviewDate: nextReviewDate,
        masteryLevel: mastery,
      );
    }

    // Bezpieczna migracja starszych rekordów v2 bez pól SM-2.
    final DateTime? baseDay = lastAnsweredAt != null
        ? DateTime(lastAnsweredAt.year, lastAnsweredAt.month, lastAnsweredAt.day)
        : null;
    return switch (status) {
      QuestionStatus.wrong => QuestionProgress(
          questionId: rawId,
          status: status,
          lastAnsweredAt: lastAnsweredAt,
          mistakeCount: rawMistakes < 0 ? 0 : rawMistakes,
          isFavorite: json['isFavorite'] as bool? ?? false,
          repetitions: 0,
          easeFactor: SpacedRepetitionState.initialEaseFactor,
          intervalDays: 0,
          nextReviewDate: baseDay,
          masteryLevel: MasteryLevel.hardMistake,
        ),
      QuestionStatus.correct => QuestionProgress(
          questionId: rawId,
          status: status,
          lastAnsweredAt: lastAnsweredAt,
          mistakeCount: rawMistakes < 0 ? 0 : rawMistakes,
          isFavorite: json['isFavorite'] as bool? ?? false,
          repetitions: 1,
          easeFactor: SpacedRepetitionState.initialEaseFactor,
          intervalDays: 1,
          nextReviewDate: baseDay?.add(const Duration(days: 1)),
          masteryLevel: MasteryLevel.learning,
        ),
      QuestionStatus.unseen => QuestionProgress(
          questionId: rawId,
          status: status,
          lastAnsweredAt: lastAnsweredAt,
          mistakeCount: rawMistakes < 0 ? 0 : rawMistakes,
          isFavorite: json['isFavorite'] as bool? ?? false,
        ),
    };
  }

  static MasteryLevel _inferMastery({
    required QuestionStatus status,
    required int repetitions,
  }) {
    return switch (status) {
      QuestionStatus.wrong => MasteryLevel.hardMistake,
      QuestionStatus.correct =>
        repetitions >= SpacedRepetitionState.masteryRepetitionsThreshold
            ? MasteryLevel.mastered
            : MasteryLevel.learning,
      QuestionStatus.unseen => MasteryLevel.newQuestion,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is QuestionProgress &&
        other.questionId == questionId &&
        other.status == status &&
        other.lastAnsweredAt == lastAnsweredAt &&
        other.mistakeCount == mistakeCount &&
        other.isFavorite == isFavorite &&
        other.repetitions == repetitions &&
        other.easeFactor == easeFactor &&
        other.intervalDays == intervalDays &&
        other.nextReviewDate == nextReviewDate &&
        other.masteryLevel == masteryLevel;
  }

  @override
  int get hashCode => Object.hash(
        questionId,
        status,
        lastAnsweredAt,
        mistakeCount,
        isFavorite,
        repetitions,
        easeFactor,
        intervalDays,
        nextReviewDate,
        masteryLevel,
      );

  @override
  String toString() =>
      'QuestionProgress(questionId: $questionId, status: ${status.name}, mistakes: $mistakeCount, fav: $isFavorite, reps: $repetitions, ef: $easeFactor, interval: ${intervalDays}d, mastery: ${masteryLevel.name})';
}

/// Niezmienny model postępu użytkownika w podziale na kategorie prawa jazdy
/// (`A`, `B`, `C`, `D`, `T`) oraz ostatnie pozycje w działach tematycznych.
@immutable
class UserProgressModel {
  static const List<String> supportedLicenses = <String>[
    'A',
    'B',
    'C',
    'D',
    'T',
  ];

  /// Mapa: kod kategorii prawa jazdy (`'A'..'T'`) -> (`questionId` -> [QuestionProgress]).
  final Map<String, Map<int, QuestionProgress>> progressByLicense;

  /// Mapa ostatnich indeksów pytań, kluczowana przez `last_index_cat_${thematicIndex}_lic_$licenseIndex`.
  final Map<String, int> lastIndices;

  const UserProgressModel({
    this.progressByLicense = const <String, Map<int, QuestionProgress>>{},
    this.lastIndices = const <String, int>{},
  });

  /// Buduje klucz zgodny ze specyfikacją dla ostatnio przeglądanego indeksu.
  static String lastIndexKey(int thematicIndex, int licenseIndex) =>
      'last_index_cat_${thematicIndex}_lic_$licenseIndex';

  /// Normalizuje kod kategorii prawa jazdy do wielkich liter (`'A'..'T'`).
  static String normalizeLicenseCode(String licenseCode) =>
      licenseCode.trim().toUpperCase();

  /// Konwertuje indeks kategorii z UI (`0..4`) na kod kategorii (`'A'..'T'`).
  static String licenseCodeForIndex(int index) {
    if (index < 0 || index >= supportedLicenses.length) {
      return supportedLicenses.first;
    }
    return supportedLicenses[index];
  }

  /// Konwertuje kod kategorii (`'A'..'T'`) na indeks UI (`0..4`).
  static int indexForLicenseCode(String licenseCode) {
    final idx = supportedLicenses.indexOf(normalizeLicenseCode(licenseCode));
    return idx >= 0 ? idx : 0;
  }

  /// Zwraca status pytania w danej kategorii lub `QuestionProgress.unseen`.
  QuestionProgress getQuestionProgress(String licenseCode, int questionId) {
    final code = normalizeLicenseCode(licenseCode);
    return progressByLicense[code]?[questionId] ??
        QuestionProgress.unseen(questionId);
  }

  /// Zlicza unikalne pytania z [questionIds], na które użytkownik już odpowiedział.
  int getAnsweredCount(String licenseCode, Iterable<int> questionIds) {
    final code = normalizeLicenseCode(licenseCode);
    final licenseMap = progressByLicense[code];
    if (licenseMap == null || licenseMap.isEmpty) return 0;

    final Set<int> uniqueAnswered = <int>{};
    for (final id in questionIds) {
      final entry = licenseMap[id];
      if (entry != null && entry.isAnswered) {
        uniqueAnswered.add(id);
      }
    }
    return uniqueAnswered.length;
  }

  /// Zlicza unikalne pytania z [questionIds] z konkretnym statusem ([QuestionStatus]).
  int getStatusCount(
    String licenseCode,
    Iterable<int> questionIds,
    QuestionStatus targetStatus,
  ) {
    final code = normalizeLicenseCode(licenseCode);
    final licenseMap = progressByLicense[code];
    if (licenseMap == null || licenseMap.isEmpty) {
      return targetStatus == QuestionStatus.unseen
          ? questionIds.toSet().length
          : 0;
    }

    final Set<int> uniqueIds = <int>{};
    int count = 0;
    for (final id in questionIds) {
      if (!uniqueIds.add(id)) continue;
      final status = licenseMap[id]?.status ?? QuestionStatus.unseen;
      if (status == targetStatus) {
        count++;
      }
    }
    return count;
  }

  /// Zwraca indeks ostatnio przeglądanego pytania dla działu i kategorii.
  int getLastIndex(int thematicIndex, int licenseIndex) {
    return lastIndices[lastIndexKey(thematicIndex, licenseIndex)] ?? 0;
  }

  UserProgressModel copyWith({
    Map<String, Map<int, QuestionProgress>>? progressByLicense,
    Map<String, int>? lastIndices,
  }) {
    return UserProgressModel(
      progressByLicense: progressByLicense ?? this.progressByLicense,
      lastIndices: lastIndices ?? this.lastIndices,
    );
  }
}

