import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Repozytorium trwałych postępów 30-godzinnego Kursu Teoretycznego OSK
/// („Przepustka do Auta”) z zapisem JSON w `SharedPreferences`, reaktywnym
/// `ValueNotifier` oraz integracją z Riverpod i synchronizacją chmurową.
class OskCourseRepository {
  static const String storageKey = 'osk_course_progress_v1';

  static final OskCourseRepository instance = OskCourseRepository._internal();

  factory OskCourseRepository() => instance;

  OskCourseRepository._internal({OskCourseCurriculumModel? curriculum})
      : _curriculum = curriculum ?? OskCourseCurriculumModel.standardCategoryB(),
        progressNotifier = ValueNotifier<OskStudentCourseProgress>(
          OskStudentCourseProgress(
            curriculum:
                curriculum ?? OskCourseCurriculumModel.standardCategoryB(),
          ),
        );

  /// Konstruktor izolowanej instancji do testów jednostkowych i widżetowych.
  @visibleForTesting
  OskCourseRepository.detached({OskCourseCurriculumModel? curriculum})
      : _curriculum = curriculum ?? OskCourseCurriculumModel.standardCategoryB(),
        progressNotifier = ValueNotifier<OskStudentCourseProgress>(
          OskStudentCourseProgress(
            curriculum:
                curriculum ?? OskCourseCurriculumModel.standardCategoryB(),
          ),
        );

  OskCourseCurriculumModel _curriculum;
  SharedPreferences? _loadedPrefs;
  String? _lastRawJson;
  bool _isInitialized = false;

  /// Reaktywny notifier postępu kursanta gotowy do nasłuchu w UI i Riverpod.
  final ValueNotifier<OskStudentCourseProgress> progressNotifier;

  bool get isInitialized => _isInitialized;
  OskCourseCurriculumModel get curriculum => _curriculum;
  OskStudentCourseProgress get progress => progressNotifier.value;

  /// Podmienia aktywny program nauczania (np. po załadowaniu pełnych modułów 01..22)
  /// i odświeża powiązanie w bieżącym stanie postępu.
  void setCurriculum(OskCourseCurriculumModel curriculum) {
    _curriculum = curriculum;
    progressNotifier.value = progressNotifier.value.withCurriculum(curriculum);
  }

  /// Wczytuje i synchronizuje stan kursu z `SharedPreferences`.
  Future<void> ensureInitialized({SharedPreferences? prefs}) async {
    final SharedPreferences resolvedPrefs =
        prefs ?? await SharedPreferences.getInstance();
    syncFromPrefs(resolvedPrefs);
  }

  /// Synchronizuje stan w pamięci z przekazaną instancją `SharedPreferences`.
  void syncFromPrefs(SharedPreferences prefs) {
    final String? raw = prefs.getString(storageKey);
    if (_isInitialized &&
        identical(_loadedPrefs, prefs) &&
        _lastRawJson == raw) {
      return;
    }

    _loadedPrefs = prefs;
    _lastRawJson = raw;

    if (raw == null || raw.trim().isEmpty) {
      progressNotifier.value = OskStudentCourseProgress(
        curriculum: _curriculum,
      );
      _isInitialized = true;
      return;
    }

    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        progressNotifier.value = OskStudentCourseProgress.fromJson(
          decoded,
          curriculum: _curriculum,
        );
      } else {
        progressNotifier.value = OskStudentCourseProgress(
          curriculum: _curriculum,
        );
      }
    } catch (_) {
      progressNotifier.value = OskStudentCourseProgress(
        curriculum: _curriculum,
      );
    }

    _isInitialized = true;
  }

  /// Aktualizuje dane kursanta oraz powiązanie ze szkołą jazdy (OSK).
  Future<void> updateStudentProfile({
    String? studentFullName,
    String? pkkNumber,
    String? oskSchoolName,
    String? oskAccessCode,
  }) async {
    final OskStudentCourseProgress next = progress.copyWith(
      studentFullName: studentFullName,
      pkkNumber: pkkNumber,
      oskSchoolName: oskSchoolName,
      oskAccessCode: oskAccessCode,
      updatedAt: DateTime.now(),
    );
    await _commit(next);
  }

  /// Oznacza slajd wykładowy jako ukończony (po spełnieniu wymogu czasowego).
  Future<void> markSlideCompleted(String slideId) async {
    final String normalized = slideId.trim();
    if (normalized.isEmpty || progress.completedSlideIds.contains(normalized)) {
      return;
    }
    final Set<String> updatedSlides = Set<String>.from(
      progress.completedSlideIds,
    )..add(normalized);
    final OskStudentCourseProgress next = progress.copyWith(
      completedSlideIds: Set<String>.unmodifiable(updatedSlides),
      updatedAt: DateTime.now(),
    );
    await _commit(next);
  }

  /// Dopisuje rzeczywiście przepracowany czas nauki (w sekundach) dla modułu `1..22`.
  Future<void> addActiveStudySeconds(int moduleNumber, int seconds) async {
    if (moduleNumber < 1 ||
        moduleNumber > OskCourseCurriculumModel.totalModulesCount ||
        seconds <= 0) {
      return;
    }
    final Map<int, int> updatedMap = Map<int, int>.from(
      progress.activeStudySecondsPerModule,
    );
    updatedMap[moduleNumber] = (updatedMap[moduleNumber] ?? 0) + seconds;
    final OskStudentCourseProgress next = progress.copyWith(
      activeStudySecondsPerModule: Map<int, int>.unmodifiable(updatedMap),
      updatedAt: DateTime.now(),
    );
    await _commit(next);
  }

  /// Zapisuje wynik testu kontrolnego modułu `1..22`, zachowując najlepszy rezultat `%`.
  Future<void> recordModuleQuizScore(int moduleNumber, int scorePercent) async {
    if (moduleNumber < 1 ||
        moduleNumber > OskCourseCurriculumModel.totalModulesCount) {
      return;
    }
    final int clampedScore = scorePercent.clamp(0, 100);
    final int currentBest = progress.moduleQuizBestScores[moduleNumber] ?? 0;
    final int nextBest = math.max(currentBest, clampedScore);

    if (nextBest == currentBest &&
        progress.moduleQuizBestScores.containsKey(moduleNumber)) {
      return;
    }

    final Map<int, int> updatedScores = Map<int, int>.from(
      progress.moduleQuizBestScores,
    );
    updatedScores[moduleNumber] = nextBest;

    final OskStudentCourseProgress next = progress.copyWith(
      moduleQuizBestScores: Map<int, int>.unmodifiable(updatedScores),
      updatedAt: DateTime.now(),
    );
    await _commit(next);
    if (identical(this, instance) &&
        clampedScore >= OskCourseCurriculumModel.defaultPassingQuizPercent) {
      unawaited(OskCloudSyncService.instance.syncNow());
    }
  }

  /// Dodaje pełny rekord podejścia do oficjalnego egzaminu wewnętrznego OSK (32 pytania).
  Future<void> recordInternalExamAttempt(
    OskInternalExamAttemptRecord attempt,
  ) async {
    final List<OskInternalExamAttemptRecord> updatedAttempts =
        <OskInternalExamAttemptRecord>[
      attempt,
      ...progress.internalExamAttempts,
    ];
    final OskStudentCourseProgress next = progress.copyWith(
      internalExamAttempts:
          List<OskInternalExamAttemptRecord>.unmodifiable(updatedAttempts),
      updatedAt: DateTime.now(),
    );
    await _commit(next);
  }

  /// Zastępuje stan postępu (np. po synchronizacji z chmurą OSK).
  Future<void> replaceProgress(OskStudentCourseProgress newProgress) async {
    await _commit(
      newProgress.withCurriculum(_curriculum).copyWith(
            updatedAt: newProgress.updatedAt ?? DateTime.now(),
          ),
    );
  }

  /// Eksportuje aktualny stan postępu do mapy JSON gotowej do synchronizacji chmurowej.
  Map<String, dynamic> exportToJson() => progress.toJson();

  /// Importuje stan postępu z mapy JSON (np. z chmury OSK lub kopii zapasowej).
  Future<void> importFromJson(Map<String, dynamic> json) async {
    final OskStudentCourseProgress imported = OskStudentCourseProgress.fromJson(
      json,
      curriculum: _curriculum,
    );
    await _commit(imported);
  }

  /// Resetuje postęp kursu OSK w pamięci i w `SharedPreferences`.
  Future<void> resetProgress() async {
    await _commit(OskStudentCourseProgress(curriculum: _curriculum));
  }

  Future<void> _commit(OskStudentCourseProgress next) async {
    final OskStudentCourseProgress resolved = next.withCurriculum(_curriculum);
    progressNotifier.value = resolved;
    final String encoded = jsonEncode(resolved.toJson());
    _lastRawJson = encoded;

    final SharedPreferences prefs =
        _loadedPrefs ?? await SharedPreferences.getInstance();
    _loadedPrefs = prefs;
    _isInitialized = true;
    await prefs.setString(storageKey, encoded);
  }
}

/// Reaktywny `Notifier` Riverpod dla postępów Kursu OSK („Przepustka do Auta”).
class OskCourseProgressNotifier extends Notifier<OskStudentCourseProgress> {
  late OskCourseRepository _repository;

  @override
  OskStudentCourseProgress build() {
    _repository = OskCourseRepository.instance;
    final SharedPreferences? prefs = ref.watch(sharedPreferencesProvider);
    if (prefs != null) {
      _repository.syncFromPrefs(prefs);
    }

    void listener() {
      state = _repository.progress;
    }

    _repository.progressNotifier.addListener(listener);
    ref.onDispose(() {
      _repository.progressNotifier.removeListener(listener);
    });

    return _repository.progress;
  }

  Future<void> updateStudentProfile({
    String? studentFullName,
    String? pkkNumber,
    String? oskSchoolName,
    String? oskAccessCode,
  }) =>
      _repository.updateStudentProfile(
        studentFullName: studentFullName,
        pkkNumber: pkkNumber,
        oskSchoolName: oskSchoolName,
        oskAccessCode: oskAccessCode,
      );

  Future<void> markSlideCompleted(String slideId) =>
      _repository.markSlideCompleted(slideId);

  Future<void> addActiveStudySeconds(int moduleNumber, int seconds) =>
      _repository.addActiveStudySeconds(moduleNumber, seconds);

  Future<void> recordModuleQuizScore(int moduleNumber, int scorePercent) =>
      _repository.recordModuleQuizScore(moduleNumber, scorePercent);

  Future<void> recordInternalExamAttempt(
    OskInternalExamAttemptRecord attempt,
  ) =>
      _repository.recordInternalExamAttempt(attempt);

  Future<void> replaceProgress(OskStudentCourseProgress newProgress) =>
      _repository.replaceProgress(newProgress);

  Future<void> resetProgress() => _repository.resetProgress();
}

/// Globalny provider Riverpod udostępniający postęp kursu OSK i jego metody mutacji.
final NotifierProvider<OskCourseProgressNotifier, OskStudentCourseProgress>
    oskCourseProgressProvider =
    NotifierProvider<OskCourseProgressNotifier, OskStudentCourseProgress>(
  OskCourseProgressNotifier.new,
);
