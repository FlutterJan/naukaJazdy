import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/features/practical/models/driving_lesson_entry.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Repozytorium lokalne „Dziennika Moich Jazd” przechowujące cel godzinowy
/// oraz listę jazd w `SharedPreferences` w formacie JSON.
class DrivingLessonsRepository {
  static const String storageKey = 'driving_lessons_tracker_v1';
  static const double defaultTargetHours = 30.0;

  static final DrivingLessonsRepository instance =
      DrivingLessonsRepository._internal();

  factory DrivingLessonsRepository() => instance;

  DrivingLessonsRepository._internal();

  @visibleForTesting
  DrivingLessonsRepository.detached();

  SharedPreferences? _loadedPrefs;
  String? _lastRawJson;
  bool _isInitialized = false;

  double _targetHours = defaultTargetHours;
  List<DrivingLessonEntry> _entries = const <DrivingLessonEntry>[];

  bool get isInitialized => _isInitialized;
  double get targetHours => _targetHours;
  List<DrivingLessonEntry> get entries => _entries;

  /// Domyślna liczba godzin kursu w zależności od kategorii prawa jazdy.
  static double recommendedTargetForCategory(LicenseCategory category) {
    return switch (category) {
      LicenseCategory.a => 20.0,
      LicenseCategory.t => 20.0,
      LicenseCategory.b => 30.0,
      LicenseCategory.c => 30.0,
      LicenseCategory.d => 60.0,
    };
  }

  /// Wczytuje i synchronizuje dziennik z przekazanego lub globalnego `SharedPreferences`.
  Future<void> ensureInitialized({
    SharedPreferences? prefs,
    LicenseCategory? defaultCategory,
  }) async {
    final resolvedPrefs = prefs ?? await SharedPreferences.getInstance();
    syncFromPrefs(resolvedPrefs, defaultCategory: defaultCategory);
  }

  /// Synchronizuje stan w pamięci z instancją `SharedPreferences` (wykrywa podmianę mocków w testach).
  void syncFromPrefs(
    SharedPreferences prefs, {
    LicenseCategory? defaultCategory,
  }) {
    final raw = prefs.getString(storageKey);
    if (_isInitialized && identical(_loadedPrefs, prefs) && _lastRawJson == raw) {
      return;
    }

    _loadedPrefs = prefs;
    _lastRawJson = raw;

    if (raw == null || raw.trim().isEmpty) {
      _targetHours = defaultCategory != null
          ? recommendedTargetForCategory(defaultCategory)
          : defaultTargetHours;
      _entries = const <DrivingLessonEntry>[];
      _isInitialized = true;
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final rawTarget = (decoded['targetHours'] as num?)?.toDouble();
        _targetHours = (rawTarget != null && rawTarget >= 1 && rawTarget <= 200)
            ? rawTarget
            : defaultTargetHours;

        final rawEntries =
            decoded['entries'] as List<dynamic>? ?? const <dynamic>[];
        final parsed = <DrivingLessonEntry>[];
        for (final item in rawEntries) {
          if (item is Map<String, dynamic>) {
            final entry = DrivingLessonEntry.fromJson(item);
            if (entry.id.isNotEmpty) {
              parsed.add(entry);
            }
          }
        }
        parsed.sort((a, b) => b.date.compareTo(a.date));
        _entries = List<DrivingLessonEntry>.unmodifiable(parsed);
      } else {
        _targetHours = defaultTargetHours;
        _entries = const <DrivingLessonEntry>[];
      }
    } catch (_) {
      _targetHours = defaultTargetHours;
      _entries = const <DrivingLessonEntry>[];
    }

    _isInitialized = true;
  }

  DrivingLessonsSummary computeSummary() {
    return DrivingLessonsSummary.fromEntries(
      _entries,
      targetHours: _targetHours,
    );
  }

  Future<void> setTargetHours(double nextTarget) async {
    final clamped = nextTarget.clamp(1.0, 200.0);
    _targetHours = clamped;
    await _persist();
  }

  Future<void> addOrUpdateEntry(DrivingLessonEntry entry) async {
    final updated = List<DrivingLessonEntry>.from(_entries);
    final idx = updated.indexWhere((e) => e.id == entry.id);
    if (idx >= 0) {
      updated[idx] = entry;
    } else {
      updated.add(entry);
    }
    updated.sort((a, b) => b.date.compareTo(a.date));
    _entries = List<DrivingLessonEntry>.unmodifiable(updated);
    await _persist();
  }

  Future<void> deleteEntry(String id) async {
    final updated = _entries.where((e) => e.id != id).toList(growable: false);
    _entries = List<DrivingLessonEntry>.unmodifiable(updated);
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = _loadedPrefs ?? await SharedPreferences.getInstance();
    _loadedPrefs = prefs;

    final payload = jsonEncode(<String, dynamic>{
      'version': 1,
      'targetHours': _targetHours,
      'entries': _entries.map((e) => e.toJson()).toList(growable: false),
    });
    _lastRawJson = payload;
    await prefs.setString(storageKey, payload);
  }

  @visibleForTesting
  void resetCache() {
    _loadedPrefs = null;
    _lastRawJson = null;
    _targetHours = defaultTargetHours;
    _entries = const <DrivingLessonEntry>[];
    _isInitialized = false;
  }
}

