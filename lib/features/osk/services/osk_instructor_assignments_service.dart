import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Status zdalnego zadania treningowego zleconego kursantowi przez instruktora OSK.
enum OskAssignmentStatus {
  pending('Oczekuje'),
  inProgress('W trakcie'),
  completed('Wykonano');

  final String label;
  const OskAssignmentStatus(this.label);
}

/// Gotowy szablon celowanego zadania treningowego przed kolejną jazdą.
@immutable
class OskHomeworkTemplate {
  final String id;
  final String title;
  final List<int> categoryIndices;
  final int questionCount;
  final String defaultInstructorNote;
  final List<String> relatedSigns;

  const OskHomeworkTemplate({
    required this.id,
    required this.title,
    required this.categoryIndices,
    required this.questionCount,
    required this.defaultInstructorNote,
    this.relatedSigns = const <String>[],
  });
}

/// Zdalne zadanie treningowe przypisane kursantowi przez instruktora jazdy.
@immutable
class OskInstructorAssignment {
  final String id;
  final String studentId;
  final String studentName;
  final String instructorName;
  final String? templateId;
  final String title;
  final String instructorNote;
  final List<int> categoryIndices;
  final int targetQuestionCount;
  final List<int> answeredQuestionIds;
  final int correctCount;
  final DateTime assignedAt;
  final DateTime dueAt;
  final DateTime? completedAt;

  const OskInstructorAssignment({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.instructorName,
    this.templateId,
    required this.title,
    required this.instructorNote,
    required this.categoryIndices,
    required this.targetQuestionCount,
    this.answeredQuestionIds = const <int>[],
    this.correctCount = 0,
    required this.assignedAt,
    required this.dueAt,
    this.completedAt,
  });

  int get answeredCount => answeredQuestionIds.length;

  bool get isCompleted =>
      completedAt != null ||
      (targetQuestionCount > 0 && answeredCount >= targetQuestionCount);

  OskAssignmentStatus get status {
    if (isCompleted) return OskAssignmentStatus.completed;
    if (answeredCount > 0) return OskAssignmentStatus.inProgress;
    return OskAssignmentStatus.pending;
  }

  int get scorePercent {
    if (targetQuestionCount <= 0) return 0;
    return ((correctCount / targetQuestionCount) * 100).round().clamp(0, 100);
  }

  double get progressRatio {
    if (targetQuestionCount <= 0) return 0;
    return (answeredCount / targetQuestionCount).clamp(0.0, 1.0);
  }

  /// Etykieta statusu wyświetlana w Panelu Instruktora OSK.
  String get adminStatusLabel {
    if (isCompleted) {
      return '✅ Wykonano (Wynik: $correctCount/$targetQuestionCount – $scorePercent%)';
    }
    if (answeredCount > 0) {
      return '⏳ W trakcie ($answeredCount/$targetQuestionCount)';
    }
    return '📚 Oczekuje (0/$targetQuestionCount)';
  }

  /// Etykieta przycisku CTA na karcie kursanta.
  String get solveButtonLabel {
    final int clamped = answeredCount.clamp(0, targetQuestionCount);
    return 'Rozwiąż zadanie teraz ($clamped/$targetQuestionCount)';
  }

  OskInstructorAssignment copyWith({
    String? id,
    String? studentId,
    String? studentName,
    String? instructorName,
    String? templateId,
    String? title,
    String? instructorNote,
    List<int>? categoryIndices,
    int? targetQuestionCount,
    List<int>? answeredQuestionIds,
    int? correctCount,
    DateTime? assignedAt,
    DateTime? dueAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return OskInstructorAssignment(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      instructorName: instructorName ?? this.instructorName,
      templateId: templateId ?? this.templateId,
      title: title ?? this.title,
      instructorNote: instructorNote ?? this.instructorNote,
      categoryIndices: categoryIndices ?? this.categoryIndices,
      targetQuestionCount: targetQuestionCount ?? this.targetQuestionCount,
      answeredQuestionIds: answeredQuestionIds ?? this.answeredQuestionIds,
      correctCount: correctCount ?? this.correctCount,
      assignedAt: assignedAt ?? this.assignedAt,
      dueAt: dueAt ?? this.dueAt,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'studentId': studentId,
      'studentName': studentName,
      'instructorName': instructorName,
      'templateId': templateId,
      'title': title,
      'instructorNote': instructorNote,
      'categoryIndices': categoryIndices,
      'targetQuestionCount': targetQuestionCount,
      'answeredQuestionIds': answeredQuestionIds,
      'correctCount': correctCount,
      'assignedAt': assignedAt.toIso8601String(),
      'dueAt': dueAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  factory OskInstructorAssignment.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawCategories =
        json['categoryIndices'] as List<dynamic>? ?? const <dynamic>[];
    final List<dynamic> rawAnswered =
        json['answeredQuestionIds'] as List<dynamic>? ?? const <dynamic>[];

    return OskInstructorAssignment(
      id: json['id'] as String? ?? '',
      studentId: json['studentId'] as String? ?? '',
      studentName: json['studentName'] as String? ?? 'Kursant',
      instructorName: json['instructorName'] as String? ?? 'Piotr Nowak',
      templateId: json['templateId'] as String?,
      title: json['title'] as String? ?? '',
      instructorNote: json['instructorNote'] as String? ?? '',
      categoryIndices: rawCategories
          .map((dynamic e) => (e as num).toInt())
          .toList(growable: false),
      targetQuestionCount: (json['targetQuestionCount'] as num?)?.toInt() ?? 20,
      answeredQuestionIds: rawAnswered
          .map((dynamic e) => (e as num).toInt())
          .toList(growable: false),
      correctCount: (json['correctCount'] as num?)?.toInt() ?? 0,
      assignedAt: DateTime.tryParse(json['assignedAt'] as String? ?? '') ??
          DateTime(2026, 11, 22, 12),
      dueAt: DateTime.tryParse(json['dueAt'] as String? ?? '') ??
          DateTime(2026, 11, 23, 18),
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'] as String)
          : null,
    );
  }
}

/// Serwis Zdalnych Zadań Treningowych od Instruktora OSK.
///
/// Umożliwia instruktorowi zlecenie kursantowi pakietu pytań przed kolejną
/// jazdą (z 5 gotowych szablonów lub dowolnego z 22 działów) oraz automatycznie
/// raportuje wynik z powrotem do Panelu Instruktora.
class OskInstructorAssignmentsService extends ChangeNotifier {
  static final OskInstructorAssignmentsService instance =
      OskInstructorAssignmentsService._internal();

  static const String _prefsKey = 'osk_instructor_assignments_v1';

  /// 5 gotowych szablonów treningowych przed kolejną jazdą w mieście lub na placu.
  static const List<OskHomeworkTemplate> templates = <OskHomeworkTemplate>[
    OskHomeworkTemplate(
      id: 'tpl_roundabouts_priority',
      title: 'Skrzyżowania z pierwszeństwem łamanym i ronda (20 pytań)',
      categoryIndices: <int>[8, 1],
      questionCount: 20,
      defaultInstructorNote:
          'Po 4. godzinie jazdy po mieście: utrwal wjazd na rondo z A-7, zjazd z pasa zewnętrznego i tabliczkę T-6a.',
      relatedSigns: <String>['C-12', 'A-7', 'D-1', 'T-6a'],
    ),
    OskHomeworkTemplate(
      id: 'tpl_traffic_signals',
      title: 'Sygnalizacja świetlna S-1, S-2, S-3 i kierujący ruchem (20 pytań)',
      categoryIndices: <int>[6, 7],
      questionCount: 20,
      defaultInstructorNote:
          'Zwróć uwagę na warunkowy skręt na strzałce S-2 (obowiązkowe zatrzymanie przed sygnalizatorem) oraz sygnały S-3.',
      relatedSigns: <String>['S-1', 'S-2', 'S-3'],
    ),
    OskHomeworkTemplate(
      id: 'tpl_stopping_prohibitions',
      title: 'Znaki zakazu zatrzymywania B-35/B-36 i manewry w mieście (20 pytań)',
      categoryIndices: <int>[2, 11, 10],
      questionCount: 20,
      defaultInstructorNote:
          'Rozróżnij B-35 (postój > 1 min) od B-36 (zakaz zatrzymywania) oraz sprawdź działanie tabliczek T-25a/b/c.',
      relatedSigns: <String>['B-35', 'B-36', 'T-25a'],
    ),
    OskHomeworkTemplate(
      id: 'tpl_lane_change_overtaking',
      title: 'Zmiana pasa ruchu, wyprzedzanie i prędkości (20 pytań)',
      categoryIndices: <int>[10, 9],
      questionCount: 20,
      defaultInstructorNote:
          'Powtórz zakazy wyprzedzania przed przejściem dla pieszych i na skrzyżowaniu oraz regułę jazdy na suwak.',
      relatedSigns: <String>['B-25', 'P-4', 'D-40'],
    ),
    OskHomeworkTemplate(
      id: 'tpl_under_hood_lights',
      title: 'Czynności pod maską i światła przed egzaminem na placu (15 pytań)',
      categoryIndices: <int>[14, 16, 18],
      questionCount: 15,
      defaultInstructorNote:
          'Przygotowanie do zadania 1 na placu manewrowym WORD: płyny eksploatacyjne, kontrolki i światła zewnętrzne.',
      relatedSigns: <String>[],
    ),
  ];

  OskInstructorAssignmentsService._internal();

  SharedPreferences? _prefs;
  final List<OskInstructorAssignment> _assignments = <OskInstructorAssignment>[];
  int _sequenceCounter = 1;

  List<OskInstructorAssignment> get assignments =>
      List<OskInstructorAssignment>.unmodifiable(_assignments);

  Future<void> init([SharedPreferences? prefs]) async {
    _prefs = prefs ?? _prefs;
    if (_prefs == null) {
      try {
        _prefs = await SharedPreferences.getInstance();
      } catch (_) {
        // W środowisku testowym bez pluginu SharedPreferences działamy w pamięci.
      }
    }
    _loadFromPrefs();
  }

  void _loadFromPrefs() {
    final String? raw = _prefs?.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      _assignments
        ..clear()
        ..addAll(
          decoded.whereType<Map<String, dynamic>>().map(
                OskInstructorAssignment.fromJson,
              ),
        );
      _sequenceCounter = _assignments.length + 1;
      notifyListeners();
    } catch (_) {
      // Ignorujemy uszkodzone dane i zachowujemy czysty stan.
    }
  }

  Future<void> _persist() async {
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) return;
    try {
      final String encoded = jsonEncode(
        _assignments
            .map((OskInstructorAssignment item) => item.toJson())
            .toList(growable: false),
      );
      await prefs.setString(_prefsKey, encoded);
    } catch (_) {
      // Nie przerywamy przepływu UI w razie błędu zapisu.
    }
  }

  /// Zleca kursantowi zadanie na podstawie jednego z 5 gotowych szablonów.
  OskInstructorAssignment assignFromTemplate({
    required String studentId,
    required String studentName,
    String instructorName = 'Piotr Nowak',
    required OskHomeworkTemplate template,
    String? customNote,
    DateTime? dueAt,
    DateTime? now,
  }) {
    final DateTime createdAt = now ?? DateTime.now();
    final DateTime deadline =
        dueAt ?? DateTime(createdAt.year, createdAt.month, createdAt.day + 1, 18);
    final String note = (customNote != null && customNote.trim().isNotEmpty)
        ? customNote.trim()
        : template.defaultInstructorNote;

    final OskInstructorAssignment assignment = OskInstructorAssignment(
      id: 'hw_${createdAt.millisecondsSinceEpoch}_${_sequenceCounter++}',
      studentId: studentId,
      studentName: studentName,
      instructorName: instructorName.trim().isEmpty
          ? 'Piotr Nowak'
          : instructorName.trim(),
      templateId: template.id,
      title: template.title,
      instructorNote: note,
      categoryIndices: template.categoryIndices,
      targetQuestionCount: template.questionCount,
      assignedAt: createdAt,
      dueAt: deadline,
    );

    _assignments.insert(0, assignment);
    _persist();
    notifyListeners();
    return assignment;
  }

  /// Zleca kursantowi zadanie dla dowolnego działu tematycznego (1..22).
  OskInstructorAssignment assignCustomTopic({
    required String studentId,
    required String studentName,
    String instructorName = 'Piotr Nowak',
    required String title,
    required List<int> categoryIndices,
    int questionCount = 20,
    String instructorNote = '',
    DateTime? dueAt,
    DateTime? now,
  }) {
    final DateTime createdAt = now ?? DateTime.now();
    final DateTime deadline =
        dueAt ?? DateTime(createdAt.year, createdAt.month, createdAt.day + 1, 18);
    final String cleanTitle = title.trim().isEmpty
        ? 'Zadanie powtórkowe ($questionCount pytań)'
        : title.trim();
    final String cleanNote = instructorNote.trim().isEmpty
        ? 'Rozwiąż pakiet pytań przed kolejną jazdą praktyczną.'
        : instructorNote.trim();

    final OskInstructorAssignment assignment = OskInstructorAssignment(
      id: 'hw_${createdAt.millisecondsSinceEpoch}_${_sequenceCounter++}',
      studentId: studentId,
      studentName: studentName,
      instructorName: instructorName.trim().isEmpty
          ? 'Piotr Nowak'
          : instructorName.trim(),
      title: cleanTitle,
      instructorNote: cleanNote,
      categoryIndices: categoryIndices.isEmpty
          ? const <int>[8]
          : List<int>.unmodifiable(categoryIndices),
      targetQuestionCount: questionCount.clamp(1, 50),
      assignedAt: createdAt,
      dueAt: deadline,
    );

    _assignments.insert(0, assignment);
    _persist();
    notifyListeners();
    return assignment;
  }

  /// Rejestruje pojedynczą odpowiedź kursanta w ramach aktywnego zadania.
  OskInstructorAssignment? recordQuestionAnswer({
    required String assignmentId,
    required int questionId,
    required bool isCorrect,
    DateTime? now,
  }) {
    final int idx = _assignments.indexWhere((OskInstructorAssignment a) => a.id == assignmentId);
    if (idx < 0) return null;

    final OskInstructorAssignment current = _assignments[idx];
    if (current.answeredQuestionIds.contains(questionId)) {
      return current;
    }

    final List<int> nextAnswered = <int>[
      ...current.answeredQuestionIds,
      questionId,
    ];
    final int nextCorrect = current.correctCount + (isCorrect ? 1 : 0);
    final bool finished = nextAnswered.length >= current.targetQuestionCount;

    final OskInstructorAssignment updated = current.copyWith(
      answeredQuestionIds: List<int>.unmodifiable(nextAnswered),
      correctCount: nextCorrect,
      completedAt: finished ? (now ?? DateTime.now()) : null,
    );

    _assignments[idx] = updated;
    _persist();
    notifyListeners();
    return updated;
  }

  /// Oznacza zadanie jako ukończone z podanym wynikiem (np. po zakończeniu sesji).
  OskInstructorAssignment? completeAssignment({
    required String assignmentId,
    required int correctCount,
    int? answeredCount,
    DateTime? now,
  }) {
    final int idx = _assignments.indexWhere((OskInstructorAssignment a) => a.id == assignmentId);
    if (idx < 0) return null;

    final OskInstructorAssignment current = _assignments[idx];
    final int totalAnswered =
        (answeredCount ?? current.targetQuestionCount).clamp(0, current.targetQuestionCount);
    final List<int> syntheticAnswered = current.answeredQuestionIds.length >= totalAnswered
        ? current.answeredQuestionIds
        : List<int>.generate(
            totalAnswered,
            (int i) => i < current.answeredQuestionIds.length
                ? current.answeredQuestionIds[i]
                : -(i + 1),
            growable: false,
          );

    final OskInstructorAssignment updated = current.copyWith(
      answeredQuestionIds: syntheticAnswered,
      correctCount: correctCount.clamp(0, current.targetQuestionCount),
      completedAt: now ?? DateTime.now(),
    );

    _assignments[idx] = updated;
    _persist();
    notifyListeners();
    return updated;
  }

  /// Zwraca wszystkie zadania danego kursanta (najnowsze pierwsze).
  List<OskInstructorAssignment> getAssignmentsForStudent(String studentId) {
    return _assignments
        .where((OskInstructorAssignment a) => a.studentId == studentId)
        .toList(growable: false);
  }

  /// Zwraca najnowsze zadanie danego kursanta (do wyświetlenia statusu w Panelu Instruktora).
  OskInstructorAssignment? getLatestAssignmentForStudent(String studentId) {
    for (final OskInstructorAssignment item in _assignments) {
      if (item.studentId == studentId) return item;
    }
    return null;
  }

  /// Zwraca aktywne (lub ostatnio ukończone) zadanie do wyświetlenia na ekranie kursanta.
  ///
  /// Jeśli [studentId] jest null, zwraca najnowsze zadanie w serwisie (najpierw
  /// nieukończone, w przeciwnym razie ostatnio ukończone).
  OskInstructorAssignment? getVisibleAssignmentForStudent({String? studentId}) {
    final Iterable<OskInstructorAssignment> pool = studentId == null
        ? _assignments
        : _assignments.where((OskInstructorAssignment a) => a.studentId == studentId);

    for (final OskInstructorAssignment item in pool) {
      if (!item.isCompleted) return item;
    }
    for (final OskInstructorAssignment item in pool) {
      return item;
    }
    return null;
  }

  @visibleForTesting
  void resetForTesting() {
    _assignments.clear();
    _sequenceCounter = 1;
    _prefs?.remove(_prefsKey);
    notifyListeners();
  }
}
