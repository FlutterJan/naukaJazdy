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

/// Niezmienny model postępu użytkownika dla pojedynczego pytania.
@immutable
class QuestionProgress {
  final int questionId;
  final QuestionStatus status;
  final DateTime? lastAnsweredAt;
  final int mistakeCount;
  final bool isFavorite;

  const QuestionProgress({
    required this.questionId,
    this.status = QuestionStatus.unseen,
    this.lastAnsweredAt,
    this.mistakeCount = 0,
    this.isFavorite = false,
  });

  /// Tworzy domyślny stan dla pytania, na które jeszcze nie udzielono odpowiedzi.
  const QuestionProgress.unseen(this.questionId)
      : status = QuestionStatus.unseen,
        lastAnsweredAt = null,
        mistakeCount = 0,
        isFavorite = false;

  /// Czy użytkownik udzielił już przynajmniej jednej odpowiedzi (poprawnej lub błędnej).
  bool get isAnswered =>
      status == QuestionStatus.correct || status == QuestionStatus.wrong;

  QuestionProgress copyWith({
    int? questionId,
    QuestionStatus? status,
    DateTime? lastAnsweredAt,
    bool clearLastAnsweredAt = false,
    int? mistakeCount,
    bool? isFavorite,
  }) {
    return QuestionProgress(
      questionId: questionId ?? this.questionId,
      status: status ?? this.status,
      lastAnsweredAt: clearLastAnsweredAt
          ? null
          : (lastAnsweredAt ?? this.lastAnsweredAt),
      mistakeCount: mistakeCount ?? this.mistakeCount,
      isFavorite: isFavorite ?? this.isFavorite,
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
    };
  }

  factory QuestionProgress.fromJson(Map<String, dynamic> json) {
    final int rawId = (json['questionId'] as num?)?.toInt() ?? 0;
    final int rawMistakes = (json['mistakeCount'] as num?)?.toInt() ?? 0;
    final String? rawDate = json['lastAnsweredAt'] as String?;

    return QuestionProgress(
      questionId: rawId,
      status: QuestionStatus.fromString(json['status'] as String?),
      lastAnsweredAt: rawDate != null ? DateTime.tryParse(rawDate) : null,
      mistakeCount: rawMistakes < 0 ? 0 : rawMistakes,
      isFavorite: json['isFavorite'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is QuestionProgress &&
        other.questionId == questionId &&
        other.status == status &&
        other.lastAnsweredAt == lastAnsweredAt &&
        other.mistakeCount == mistakeCount &&
        other.isFavorite == isFavorite;
  }

  @override
  int get hashCode => Object.hash(
        questionId,
        status,
        lastAnsweredAt,
        mistakeCount,
        isFavorite,
      );

  @override
  String toString() =>
      'QuestionProgress(questionId: $questionId, status: ${status.name}, mistakes: $mistakeCount, fav: $isFavorite)';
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

