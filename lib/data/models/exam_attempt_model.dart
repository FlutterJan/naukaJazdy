import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';

/// Pojedyncze ukończone podejście użytkownika do symulacji egzaminu WORD.
@immutable
class ExamAttempt {
  final String id;
  final DateTime date;
  final String licenseCategory;
  final int score;
  final int maxPoints;
  final bool passed;
  final int durationSeconds;
  final List<int> wrongQuestionIds;
  final int? testIndex;
  final ExamSimulationMode? examMode;

  ExamAttempt({
    required this.id,
    required this.date,
    required String licenseCategory,
    required int score,
    int maxPoints = WordExamGenerator.maxPoints,
    bool? passed,
    required int durationSeconds,
    List<int> wrongQuestionIds = const <int>[],
    this.testIndex,
    this.examMode,
  })  : licenseCategory = UserProgressModel.normalizeLicenseCode(licenseCategory),
        maxPoints = maxPoints <= 0 ? WordExamGenerator.maxPoints : maxPoints,
        score = score < 0
            ? 0
            : (score > (maxPoints <= 0 ? WordExamGenerator.maxPoints : maxPoints)
                ? (maxPoints <= 0 ? WordExamGenerator.maxPoints : maxPoints)
                : score),
        passed = passed ?? WordExamGenerator.isPassingScore(score),
        durationSeconds = durationSeconds < 0 ? 0 : durationSeconds,
        wrongQuestionIds = List<int>.unmodifiable(wrongQuestionIds);

  Duration get duration => Duration(seconds: durationSeconds);

  double get scorePercentage =>
      maxPoints <= 0 ? 0.0 : ((score / maxPoints) * 100.0).clamp(0.0, 100.0);

  bool get isRandomWordExam => testIndex == -1;

  ExamAttempt copyWith({
    String? id,
    DateTime? date,
    String? licenseCategory,
    int? score,
    int? maxPoints,
    bool? passed,
    int? durationSeconds,
    List<int>? wrongQuestionIds,
    int? testIndex,
    ExamSimulationMode? examMode,
  }) {
    final int nextMaxPoints = maxPoints ?? this.maxPoints;
    final int nextScore = score ?? this.score;
    return ExamAttempt(
      id: id ?? this.id,
      date: date ?? this.date,
      licenseCategory: licenseCategory ?? this.licenseCategory,
      score: nextScore,
      maxPoints: nextMaxPoints,
      passed: passed ??
          (score != null ? WordExamGenerator.isPassingScore(nextScore) : this.passed),
      durationSeconds: durationSeconds ?? this.durationSeconds,
      wrongQuestionIds: wrongQuestionIds ?? this.wrongQuestionIds,
      testIndex: testIndex ?? this.testIndex,
      examMode: examMode ?? this.examMode,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'date': date.toIso8601String(),
      'licenseCategory': licenseCategory,
      'score': score,
      'maxPoints': maxPoints,
      'passed': passed,
      'durationSeconds': durationSeconds,
      'wrongQuestionIds': wrongQuestionIds,
      if (testIndex != null) 'testIndex': testIndex,
      if (examMode != null) 'examMode': examMode!.name,
    };
  }

  factory ExamAttempt.fromJson(Map<String, dynamic> json) {
    final String rawId = json['id']?.toString().trim() ?? '';
    final DateTime parsedDate =
        DateTime.tryParse(json['date']?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0);
    final int parsedMaxPoints =
        (json['maxPoints'] as num?)?.toInt() ?? WordExamGenerator.maxPoints;
    final int parsedScore = (json['score'] as num?)?.toInt() ?? 0;
    final bool parsedPassed = json['passed'] is bool
        ? json['passed'] as bool
        : WordExamGenerator.isPassingScore(parsedScore);
    final int parsedDuration = (json['durationSeconds'] as num?)?.toInt() ?? 0;

    final List<int> parsedWrongIds = <int>[];
    final Set<int> seenIds = <int>{};
    final dynamic rawWrong = json['wrongQuestionIds'];
    if (rawWrong is List) {
      for (final item in rawWrong) {
        final int? id = item is num
            ? item.toInt()
            : int.tryParse(item?.toString().trim() ?? '');
        if (id != null && seenIds.add(id)) {
          parsedWrongIds.add(id);
        }
      }
    }

    final String? rawMode = json['examMode']?.toString();
    final ExamSimulationMode? parsedMode = switch (rawMode) {
      'officialWord' => ExamSimulationMode.officialWord,
      'training' => ExamSimulationMode.training,
      _ => null,
    };

    return ExamAttempt(
      id: rawId.isNotEmpty
          ? rawId
          : 'attempt_${parsedDate.microsecondsSinceEpoch}',
      date: parsedDate,
      licenseCategory: json['licenseCategory']?.toString() ?? 'B',
      score: parsedScore,
      maxPoints: parsedMaxPoints,
      passed: parsedPassed,
      durationSeconds: parsedDuration,
      wrongQuestionIds: parsedWrongIds,
      testIndex: (json['testIndex'] as num?)?.toInt(),
      examMode: parsedMode,
    );
  }

  static ExamAttempt? tryFromJson(dynamic raw) {
    if (raw is! Map) return null;
    try {
      final map = Map<String, dynamic>.from(raw);
      return ExamAttempt.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ExamAttempt &&
        other.id == id &&
        other.date == date &&
        other.licenseCategory == licenseCategory &&
        other.score == score &&
        other.maxPoints == maxPoints &&
        other.passed == passed &&
        other.durationSeconds == durationSeconds &&
        listEquals(other.wrongQuestionIds, wrongQuestionIds) &&
        other.testIndex == testIndex &&
        other.examMode == examMode;
  }

  @override
  int get hashCode => Object.hash(
        id,
        date,
        licenseCategory,
        score,
        maxPoints,
        passed,
        durationSeconds,
        Object.hashAll(wrongQuestionIds),
        testIndex,
        examMode,
      );
}

/// Zagregowane metryki historii egzaminów prezentowane na wykresie i kafelkach statystyk.
@immutable
class ExamHistoryMetrics {
  final int totalAttempts;
  final int passedCount;
  final double? averageLast5Score;
  final int averageLast5Count;
  final double? passRatePercent;
  final ExamAttempt? bestAttempt;
  final ExamAttempt? fastestAttempt;

  /// Chronologiczna lista ostatnich podejść (od najstarszego do najnowszego) dla wykresu liniowego.
  final List<ExamAttempt> chartAttempts;

  const ExamHistoryMetrics({
    required this.totalAttempts,
    required this.passedCount,
    required this.averageLast5Score,
    required this.averageLast5Count,
    required this.passRatePercent,
    required this.bestAttempt,
    required this.fastestAttempt,
    required this.chartAttempts,
  });

  int? get bestScore => bestAttempt?.score;
  int? get fastestDurationSeconds => fastestAttempt?.durationSeconds;

  /// Buduje metryki z listy podejść posortowanej chronologicznie (`oldest -> newest`).
  factory ExamHistoryMetrics.fromChronologicalAttempts(
    List<ExamAttempt> chronologicalAttempts, {
    int chartLimit = 20,
  }) {
    if (chronologicalAttempts.isEmpty) {
      return const ExamHistoryMetrics(
        totalAttempts: 0,
        passedCount: 0,
        averageLast5Score: null,
        averageLast5Count: 0,
        passRatePercent: null,
        bestAttempt: null,
        fastestAttempt: null,
        chartAttempts: <ExamAttempt>[],
      );
    }

    final int total = chronologicalAttempts.length;
    int passed = 0;
    ExamAttempt best = chronologicalAttempts.first;
    ExamAttempt fastest = chronologicalAttempts.first;

    for (final attempt in chronologicalAttempts) {
      if (attempt.passed) {
        passed++;
      }
      if (attempt.score > best.score ||
          (attempt.score == best.score &&
              attempt.durationSeconds < best.durationSeconds) ||
          (attempt.score == best.score &&
              attempt.durationSeconds == best.durationSeconds &&
              !attempt.date.isBefore(best.date))) {
        best = attempt;
      }
      if (attempt.durationSeconds < fastest.durationSeconds ||
          (attempt.durationSeconds == fastest.durationSeconds &&
              attempt.score > fastest.score) ||
          (attempt.durationSeconds == fastest.durationSeconds &&
              attempt.score == fastest.score &&
              !attempt.date.isBefore(fastest.date))) {
        fastest = attempt;
      }
    }

    final int last5Count = math.min(5, total);
    final List<ExamAttempt> last5 =
        chronologicalAttempts.sublist(total - last5Count, total);
    final int last5Sum = last5.fold<int>(0, (sum, item) => sum + item.score);
    final double avgLast5 = last5Sum / last5Count;

    final double passRate = (passed / total) * 100.0;

    final int clampedLimit = chartLimit <= 0 ? 20 : chartLimit;
    final int chartStart = math.max(0, total - clampedLimit);
    final List<ExamAttempt> chartSlice = List<ExamAttempt>.unmodifiable(
      chronologicalAttempts.sublist(chartStart, total),
    );

    return ExamHistoryMetrics(
      totalAttempts: total,
      passedCount: passed,
      averageLast5Score: avgLast5,
      averageLast5Count: last5Count,
      passRatePercent: passRate,
      bestAttempt: best,
      fastestAttempt: fastest,
      chartAttempts: chartSlice,
    );
  }
}

