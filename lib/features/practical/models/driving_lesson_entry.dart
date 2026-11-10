import 'package:flutter/foundation.dart';

/// Lista oficjalnych elementów praktycznych możliwych do oznaczenia przy wpisie jazdy.
const List<String> drivingPracticeTags = <String>[
  'Łuk',
  'Górka',
  'Parkowanie równoległe',
  'Parkowanie prostopadłe',
  'Zawracanie',
  'Ronda',
  'Trasa egzaminacyjna',
];

/// Formatuje liczbę godzin bez zbędnego `.0` dla pełnych godzin (np. `14`, `1.5`).
String formatDrivingHours(double hours) {
  if ((hours - hours.roundToDouble()).abs() < 0.01) {
    return hours.round().toString();
  }
  return hours.toStringAsFixed(1);
}

/// Pojedynczy wpis z jazdy praktycznej przechowywany lokalnie jako JSON.
@immutable
class DrivingLessonEntry {
  final String id;
  final DateTime date;
  final double durationHours;
  final String instructorName;
  final List<String> practicedTags;
  final String note;
  final int rating;
  final bool isExtraLesson;

  const DrivingLessonEntry({
    required this.id,
    required this.date,
    required this.durationHours,
    required this.instructorName,
    this.practicedTags = const <String>[],
    this.note = '',
    this.rating = 5,
    this.isExtraLesson = false,
  });

  factory DrivingLessonEntry.fromJson(Map<String, dynamic> json) {
    final rawTags = json['practicedTags'] as List<dynamic>? ?? const <dynamic>[];
    final parsedDate = DateTime.tryParse(json['date'] as String? ?? '') ??
        DateTime.now();
    final rawDuration = (json['durationHours'] as num?)?.toDouble() ?? 1.0;
    final rawRating = (json['rating'] as num?)?.toInt() ?? 5;

    return DrivingLessonEntry(
      id: (json['id'] as String? ?? '').trim(),
      date: parsedDate,
      durationHours: rawDuration.clamp(0.5, 12.0),
      instructorName: (json['instructorName'] as String? ?? '').trim(),
      practicedTags: List<String>.unmodifiable(
        rawTags.map((e) => e.toString().trim()).where((e) => e.isNotEmpty),
      ),
      note: (json['note'] as String? ?? '').trim(),
      rating: rawRating.clamp(1, 5),
      isExtraLesson: json['isExtraLesson'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'date': date.toIso8601String(),
        'durationHours': durationHours,
        'instructorName': instructorName,
        'practicedTags': practicedTags,
        'note': note,
        'rating': rating,
        'isExtraLesson': isExtraLesson,
      };

  DrivingLessonEntry copyWith({
    String? id,
    DateTime? date,
    double? durationHours,
    String? instructorName,
    List<String>? practicedTags,
    String? note,
    int? rating,
    bool? isExtraLesson,
  }) {
    return DrivingLessonEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      durationHours: durationHours ?? this.durationHours,
      instructorName: instructorName ?? this.instructorName,
      practicedTags: practicedTags ?? this.practicedTags,
      note: note ?? this.note,
      rating: rating ?? this.rating,
      isExtraLesson: isExtraLesson ?? this.isExtraLesson,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DrivingLessonEntry &&
        other.id == id &&
        other.date == date &&
        other.durationHours == durationHours &&
        other.instructorName == instructorName &&
        listEquals(other.practicedTags, practicedTags) &&
        other.note == note &&
        other.rating == rating &&
        other.isExtraLesson == isExtraLesson;
  }

  @override
  int get hashCode => Object.hash(
        id,
        date,
        durationHours,
        instructorName,
        Object.hashAll(practicedTags),
        note,
        rating,
        isExtraLesson,
      );
}

/// Zbiorcze statystyki dziennika jazd praktycznych.
@immutable
class DrivingLessonsSummary {
  final double courseHours;
  final double extraHours;
  final double totalHours;
  final double targetHours;
  final int lessonsCount;
  final double averageRating;
  final Map<String, int> practicedTagCounts;

  const DrivingLessonsSummary({
    required this.courseHours,
    required this.extraHours,
    required this.totalHours,
    required this.targetHours,
    required this.lessonsCount,
    required this.averageRating,
    required this.practicedTagCounts,
  });

  factory DrivingLessonsSummary.fromEntries(
    List<DrivingLessonEntry> entries, {
    required double targetHours,
  }) {
    double course = 0;
    double extra = 0;
    int ratingSum = 0;
    final Map<String, int> tagCounts = <String, int>{
      for (final tag in drivingPracticeTags) tag: 0,
    };

    for (final entry in entries) {
      if (entry.isExtraLesson) {
        extra += entry.durationHours;
      } else {
        course += entry.durationHours;
      }
      ratingSum += entry.rating;
      for (final tag in entry.practicedTags) {
        tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
      }
    }

    return DrivingLessonsSummary(
      courseHours: course,
      extraHours: extra,
      totalHours: course + extra,
      targetHours: targetHours,
      lessonsCount: entries.length,
      averageRating: entries.isEmpty ? 0.0 : ratingSum / entries.length,
      practicedTagCounts: Map<String, int>.unmodifiable(tagCounts),
    );
  }

  double get progressRatio {
    if (targetHours <= 0) return 0.0;
    return (totalHours / targetHours).clamp(0.0, 1.0);
  }

  double get remainingHours =>
      (targetHours - totalHours) > 0 ? (targetHours - totalHours) : 0.0;
}

