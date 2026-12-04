import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pojedynczy wpis w Rejestrze Egzaminów Wewnętrznych Biura OSK (Tryb Kiosk).
@immutable
class KioskExamRecord {
  final String id;
  final String studentName;
  final String studentPkkOrCode;
  final String licenseCategoryCode;
  final int score;
  final int maxPoints;
  final bool passed;
  final int durationSeconds;
  final DateTime completedAt;
  final String protocolNumber;
  final String oskName;

  const KioskExamRecord({
    required this.id,
    required this.studentName,
    required this.studentPkkOrCode,
    required this.licenseCategoryCode,
    required this.score,
    required this.maxPoints,
    required this.passed,
    required this.durationSeconds,
    required this.completedAt,
    required this.protocolNumber,
    required this.oskName,
  });

  String get resultLabel => passed ? 'POZYTYWNY' : 'NEGATYWNY';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'studentName': studentName,
        'studentPkkOrCode': studentPkkOrCode,
        'licenseCategoryCode': licenseCategoryCode,
        'score': score,
        'maxPoints': maxPoints,
        'passed': passed,
        'durationSeconds': durationSeconds,
        'completedAt': completedAt.toIso8601String(),
        'protocolNumber': protocolNumber,
        'oskName': oskName,
      };

  factory KioskExamRecord.fromJson(Map<String, dynamic> json) {
    final int score = (json['score'] as num?)?.toInt() ?? 0;
    final int maxPoints =
        (json['maxPoints'] as num?)?.toInt() ?? WordExamGenerator.maxPoints;
    return KioskExamRecord(
      id: (json['id'] as String?) ?? '',
      studentName: (json['studentName'] as String?) ?? '',
      studentPkkOrCode: (json['studentPkkOrCode'] as String?) ?? '',
      licenseCategoryCode: (json['licenseCategoryCode'] as String?) ?? 'B',
      score: score,
      maxPoints: maxPoints,
      passed: (json['passed'] as bool?) ??
          WordExamGenerator.isPassingScore(score),
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      completedAt: DateTime.tryParse((json['completedAt'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      protocolNumber: (json['protocolNumber'] as String?) ?? '',
      oskName: (json['oskName'] as String?) ?? 'Ośrodek Szkolenia Kierowców',
    );
  }

  /// Formatuje oficjalny protokół tekstowy A4 gotowy do wydruku lub archiwizacji.
  String formatPrintableProtocol() {
    final String dateStr =
        '${completedAt.day.toString().padLeft(2, '0')}.${completedAt.month.toString().padLeft(2, '0')}.${completedAt.year}';
    final String timeStr =
        '${completedAt.hour.toString().padLeft(2, '0')}:${completedAt.minute.toString().padLeft(2, '0')}';
    final int mins = durationSeconds ~/ 60;
    final int secs = durationSeconds % 60;
    final String durationStr =
        '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    final String pkkDisplay =
        studentPkkOrCode.trim().isEmpty ? 'Nie podano' : studentPkkOrCode.trim();

    return '''
============================================================
PROTOKÓŁ WEWNĘTRZNEGO EGZAMINU TEORETYCZNEGO (OSK KIOSK)
============================================================
Nr protokołu:        $protocolNumber
Ośrodek (OSK):       $oskName
Data i godzina:      $dateStr, godz. $timeStr
------------------------------------------------------------
DANE OSOBY EGZAMINOWANEJ:
Imię i nazwisko:     $studentName
Nr PKK / Kod:        $pkkDisplay
Kategoria prawa j.:  $licenseCategoryCode
------------------------------------------------------------
PRZEBIEG I WYNIK EGZAMINU (STANDARD WORD 1:1):
Liczba pytań:        32 (20 podstawowych + 12 specjalistycznych)
Próg zaliczenia:     ${WordExamGenerator.passingScore} / $maxPoints pkt
Uzyskany wynik:      $score / $maxPoints pkt
Czas trwania:        $durationStr
WYNIK KOŃCOWY:       $resultLabel
============================================================
Podpis instruktora / kierownika OSK: _______________________

Podpis osoby egzaminowanej:          _______________________
============================================================''';
  }
}

/// Konfiguracja stanowiska egzaminacyjnego OSK (PIN instruktora, nazwa OSK, blokada).
@immutable
class KioskStationConfig {
  static const String defaultOskName = 'Ośrodek Szkolenia Kierowców';

  final String schoolId;
  final String instructorPin;
  final String oskName;
  final bool isLocked;

  const KioskStationConfig({
    this.schoolId = '',
    this.instructorPin = '',
    this.oskName = defaultOskName,
    this.isLocked = true,
  });

  bool get hasConfiguredLocalPin => isValidPin(instructorPin);
  bool get hasPinProtection =>
      hasConfiguredLocalPin || schoolId.trim().isNotEmpty;

  KioskStationConfig copyWith({
    String? schoolId,
    String? instructorPin,
    String? oskName,
    bool? isLocked,
  }) {
    return KioskStationConfig(
      schoolId: schoolId ?? this.schoolId,
      instructorPin: instructorPin ?? this.instructorPin,
      oskName: oskName ?? this.oskName,
      isLocked: isLocked ?? this.isLocked,
    );
  }

  static bool isValidPin(String pin) {
    return RegExp(r'^\d{4}$').hasMatch(pin);
  }
}

/// Trwały magazyn rejestru egzaminów wewnętrznych i konfiguracji stanowiska Kiosk.
class KioskExamRegistryStore {
  static const String registryPrefsKey = 'osk_kiosk_exam_registry_v1';
  static const String schoolIdPrefsKey = 'osk_kiosk_school_id_v1';
  static const String pinPrefsKey = 'osk_kiosk_instructor_pin_v1';
  static const String oskNamePrefsKey = 'osk_kiosk_osk_name_v1';
  static const String lockedPrefsKey = 'osk_kiosk_station_locked_v1';

  const KioskExamRegistryStore._();

  static Future<KioskStationConfig> loadConfig({
    SharedPreferences? prefs,
  }) async {
    final SharedPreferences resolved =
        prefs ?? await SharedPreferences.getInstance();
    final String storedSchoolId =
        (resolved.getString(schoolIdPrefsKey) ?? '').trim();
    final String storedPin = (resolved.getString(pinPrefsKey) ?? '').trim();
    final String storedName =
        resolved.getString(oskNamePrefsKey) ?? KioskStationConfig.defaultOskName;
    final bool storedLocked = resolved.getBool(lockedPrefsKey) ?? true;
    return KioskStationConfig(
      schoolId: storedSchoolId,
      instructorPin: KioskStationConfig.isValidPin(storedPin) ? storedPin : '',
      oskName: storedName.trim().isEmpty
          ? KioskStationConfig.defaultOskName
          : storedName.trim(),
      isLocked: storedLocked,
    );
  }

  static Future<void> saveConfig(
    KioskStationConfig config, {
    SharedPreferences? prefs,
  }) async {
    final SharedPreferences resolved =
        prefs ?? await SharedPreferences.getInstance();
    final String safeSchoolId = config.schoolId.trim();
    if (safeSchoolId.isNotEmpty) {
      await resolved.setString(schoolIdPrefsKey, safeSchoolId);
    } else {
      await resolved.remove(schoolIdPrefsKey);
    }

    final String cleanPin = config.instructorPin.trim();
    if (KioskStationConfig.isValidPin(cleanPin)) {
      await resolved.setString(pinPrefsKey, cleanPin);
    } else {
      await resolved.remove(pinPrefsKey);
    }

    final String safeName = config.oskName.trim().isEmpty
        ? KioskStationConfig.defaultOskName
        : config.oskName.trim();
    await resolved.setString(oskNamePrefsKey, safeName);
    await resolved.setBool(lockedPrefsKey, config.isLocked);
  }

  static Future<List<KioskExamRecord>> loadRecords({
    SharedPreferences? prefs,
  }) async {
    final SharedPreferences resolved =
        prefs ?? await SharedPreferences.getInstance();
    final String? raw = resolved.getString(registryPrefsKey);
    if (raw == null || raw.trim().isEmpty) {
      return const <KioskExamRecord>[];
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return const <KioskExamRecord>[];
      final List<KioskExamRecord> items = <KioskExamRecord>[];
      for (final Object? entry in decoded) {
        if (entry is Map<String, dynamic>) {
          items.add(KioskExamRecord.fromJson(entry));
        } else if (entry is Map) {
          items.add(
            KioskExamRecord.fromJson(
              entry.map((Object? k, Object? v) => MapEntry(k.toString(), v)),
            ),
          );
        }
      }
      items.sort((a, b) => b.completedAt.compareTo(a.completedAt));
      return items;
    } catch (_) {
      return const <KioskExamRecord>[];
    }
  }

  static Future<List<KioskExamRecord>> appendRecord(
    KioskExamRecord record, {
    SharedPreferences? prefs,
  }) async {
    final SharedPreferences resolved =
        prefs ?? await SharedPreferences.getInstance();
    final List<KioskExamRecord> current = await loadRecords(prefs: resolved);
    final List<KioskExamRecord> updated = <KioskExamRecord>[
      record,
      ...current.where((item) => item.id != record.id),
    ];
    await resolved.setString(
      registryPrefsKey,
      jsonEncode(updated.map((e) => e.toJson()).toList(growable: false)),
    );
    return updated;
  }

  static Future<void> saveRecords(
    List<KioskExamRecord> records, {
    SharedPreferences? prefs,
  }) async {
    final SharedPreferences resolved =
        prefs ?? await SharedPreferences.getInstance();
    final List<KioskExamRecord> sorted = List<KioskExamRecord>.of(records)
      ..sort((KioskExamRecord a, KioskExamRecord b) =>
          b.completedAt.compareTo(a.completedAt));
    await resolved.setString(
      registryPrefsKey,
      jsonEncode(
        sorted.map((KioskExamRecord e) => e.toJson()).toList(growable: false),
      ),
    );
  }

  static Future<void> clearRecords({SharedPreferences? prefs}) async {
    final SharedPreferences resolved =
        prefs ?? await SharedPreferences.getInstance();
    await resolved.remove(registryPrefsKey);
  }

  static String generateProtocolNumber(DateTime timestamp, int sequenceHint) {
    final String year = timestamp.year.toString();
    final String month = timestamp.month.toString().padLeft(2, '0');
    final String day = timestamp.day.toString().padLeft(2, '0');
    final String seq = (sequenceHint + 1).toString().padLeft(3, '0');
    return 'OSK/$year/$month$day/$seq';
  }

  static String exportRecordsCsv(List<KioskExamRecord> records) {
    final StringBuffer buffer = StringBuffer()
      ..writeln(
        'Nr protokolu;Data;Imie i nazwisko;PKK/Kod;Kategoria;Wynik;Maks;Status;Czas [s]',
      );
    for (final r in records) {
      final String name = r.studentName.replaceAll(';', ',');
      final String pkk = r.studentPkkOrCode.replaceAll(';', ',');
      buffer.writeln(
        '${r.protocolNumber};${r.completedAt.toIso8601String()};$name;$pkk;${r.licenseCategoryCode};${r.score};${r.maxPoints};${r.resultLabel};${r.durationSeconds}',
      );
    }
    return buffer.toString();
  }
}
