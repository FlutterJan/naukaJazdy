import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kategoria komunikatu publikowanego przez Biuro OSK dla kursantów.
enum OskAnnouncementType {
  firstAid(
    emoji: '🚑',
    shortLabel: 'Pierwsza Pomoc z ratownikiem',
    fullLabel:
        'Termin obowiązkowych zajęć z Pierwszej Pomocy z ratownikiem medycznym',
  ),
  lectureSchedule(
    emoji: '📅',
    shortLabel: 'Harmonogram wykładów / dyżur',
    fullLabel: 'Harmonogram wykładów / dyżur egzaminów wewnętrznych w biurze',
  ),
  extraDrives(
    emoji: '🚗',
    shortLabel: 'Wolne terminy jazd dodatkowych',
    fullLabel: 'Wolne terminy jazd dodatkowych przed egzaminem w WORD',
  ),
  organizational(
    emoji: '📢',
    shortLabel: 'Komunikat organizacyjny OSK',
    fullLabel: 'Ważny komunikat organizacyjny biura OSK',
  );

  final String emoji;
  final String shortLabel;
  final String fullLabel;

  const OskAnnouncementType({
    required this.emoji,
    required this.shortLabel,
    required this.fullLabel,
  });
}

/// Pojedyncze ogłoszenie / komunikat wysłany przez Biuro OSK do kursantów.
@immutable
class OskSchoolAnnouncement {
  final String id;
  final OskAnnouncementType type;
  final String title;
  final String body;
  final DateTime? eventDate;
  final String? actionUrl;
  final String? actionLabel;
  final String? targetGroupName;
  final String authorName;
  final String schoolName;
  final DateTime createdAt;
  final List<String> acknowledgedByStudentIds;
  final int targetStudentCount;

  const OskSchoolAnnouncement({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.eventDate,
    this.actionUrl,
    this.actionLabel,
    this.targetGroupName,
    this.authorName = 'Biuro OSK',
    this.schoolName = '',
    required this.createdAt,
    this.acknowledgedByStudentIds = const <String>[],
    this.targetStudentCount = 0,
  });

  bool get isForAllStudents {
    final String? group = targetGroupName?.trim();
    return group == null || group.isEmpty || group.toUpperCase() == 'ALL';
  }

  String get targetAudienceLabel =>
      isForAllStudents ? 'Wszyscy kursanci OSK' : targetGroupName!.trim();

  int get acknowledgedCount => acknowledgedByStudentIds.length;

  bool isAcknowledgedBy(String studentId) {
    final String normalized = studentId.trim();
    if (normalized.isEmpty) return false;
    return acknowledgedByStudentIds.contains(normalized);
  }

  bool matchesGroup(String? studentGroupName) {
    if (isForAllStudents) return true;
    final String? studentGroup = studentGroupName?.trim();
    if (studentGroup == null || studentGroup.isEmpty) return false;
    return studentGroup.toLowerCase() == targetGroupName!.trim().toLowerCase();
  }

  bool get hasActionLink => actionUrl != null && actionUrl!.trim().isNotEmpty;

  String get effectiveActionLabel {
    final String? custom = actionLabel?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    final String url = actionUrl?.trim() ?? '';
    if (url.startsWith('tel:')) return 'Zadzwoń do biura OSK';
    if (url.startsWith('mailto:')) return 'Napisz do biura OSK';
    return 'Otwórz szczegóły / kontakt';
  }

  /// Czytelny licznik potwierdzeń odczytu dla Panelu Kierownika OSK.
  String get confirmationCounterLabel {
    if (targetStudentCount > 0) {
      return '$acknowledgedCount / $targetStudentCount kursantów potwierdziło';
    }
    return '$acknowledgedCount kursantów potwierdziło';
  }

  double get confirmationRatio {
    if (targetStudentCount <= 0) {
      return acknowledgedCount > 0 ? 1.0 : 0.0;
    }
    return (acknowledgedCount / targetStudentCount).clamp(0.0, 1.0);
  }

  OskSchoolAnnouncement copyWith({
    String? id,
    OskAnnouncementType? type,
    String? title,
    String? body,
    DateTime? eventDate,
    bool clearEventDate = false,
    String? actionUrl,
    String? actionLabel,
    String? targetGroupName,
    String? authorName,
    String? schoolName,
    DateTime? createdAt,
    List<String>? acknowledgedByStudentIds,
    int? targetStudentCount,
  }) {
    return OskSchoolAnnouncement(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      eventDate: clearEventDate ? null : (eventDate ?? this.eventDate),
      actionUrl: actionUrl ?? this.actionUrl,
      actionLabel: actionLabel ?? this.actionLabel,
      targetGroupName: targetGroupName ?? this.targetGroupName,
      authorName: authorName ?? this.authorName,
      schoolName: schoolName ?? this.schoolName,
      createdAt: createdAt ?? this.createdAt,
      acknowledgedByStudentIds:
          acknowledgedByStudentIds ?? this.acknowledgedByStudentIds,
      targetStudentCount: targetStudentCount ?? this.targetStudentCount,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'type': type.name,
      'title': title,
      'body': body,
      'eventDate': eventDate?.toIso8601String(),
      'actionUrl': actionUrl,
      'actionLabel': actionLabel,
      'targetGroupName': targetGroupName,
      'authorName': authorName,
      'schoolName': schoolName,
      'createdAt': createdAt.toIso8601String(),
      'acknowledgedByStudentIds': acknowledgedByStudentIds,
      'targetStudentCount': targetStudentCount,
    };
  }

  factory OskSchoolAnnouncement.fromJson(Map<String, dynamic> json) {
    final String typeName = json['type']?.toString() ?? '';
    final OskAnnouncementType parsedType = OskAnnouncementType.values
            .where((OskAnnouncementType t) => t.name == typeName)
            .firstOrNull ??
        OskAnnouncementType.organizational;

    final List<String> ackIds =
        (json['acknowledgedByStudentIds'] as List<dynamic>? ??
                const <dynamic>[])
            .map((dynamic e) => e.toString())
            .where((String s) => s.trim().isNotEmpty)
            .toList();

    return OskSchoolAnnouncement(
      id: json['id']?.toString() ?? '',
      type: parsedType,
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      eventDate: json['eventDate'] != null
          ? DateTime.tryParse(json['eventDate'].toString())
          : null,
      actionUrl: json['actionUrl']?.toString(),
      actionLabel: json['actionLabel']?.toString(),
      targetGroupName: json['targetGroupName']?.toString(),
      authorName: json['authorName']?.toString() ?? 'Biuro OSK',
      schoolName: json['schoolName']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      acknowledgedByStudentIds: ackIds,
      targetStudentCount: (json['targetStudentCount'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Serwis Tablicy Ogłoszeń i Komunikatów Szkoły Jazdy (Biuro OSK ➔ Kursanci).
class OskSchoolAnnouncementsService extends ChangeNotifier {
  static const String _storageKey = 'osk_school_announcements_v1';

  static final OskSchoolAnnouncementsService instance =
      OskSchoolAnnouncementsService._();

  OskSchoolAnnouncementsService._();

  /// Konstruktor do izolowanych testów jednostkowych i widżetowych.
  OskSchoolAnnouncementsService.forTesting({SharedPreferences? prefs})
      : _prefs = prefs {
    if (prefs != null) {
      _loadFromPrefs(prefs);
    }
  }

  SharedPreferences? _prefs;
  final List<OskSchoolAnnouncement> _announcements = <OskSchoolAnnouncement>[];
  int _idCounter = 0;

  List<OskSchoolAnnouncement> get announcements =>
      List<OskSchoolAnnouncement>.unmodifiable(_announcements);

  Future<void> initialize(SharedPreferences prefs) async {
    _prefs = prefs;
    _loadFromPrefs(prefs);
    notifyListeners();
  }

  void resetForTesting({SharedPreferences? prefs}) {
    _announcements.clear();
    _idCounter = 0;
    _prefs = prefs;
    if (prefs != null) {
      _loadFromPrefs(prefs);
    }
    notifyListeners();
  }

  void _loadFromPrefs(SharedPreferences prefs) {
    final String? raw = prefs.getString(_storageKey);
    _announcements.clear();
    if (raw == null || raw.trim().isEmpty) return;

    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is List<dynamic>) {
        for (final dynamic item in decoded) {
          if (item is Map<String, dynamic>) {
            _announcements.add(OskSchoolAnnouncement.fromJson(item));
          } else if (item is Map) {
            _announcements.add(
              OskSchoolAnnouncement.fromJson(Map<String, dynamic>.from(item)),
            );
          }
        }
        _announcements.sort(
          (OskSchoolAnnouncement a, OskSchoolAnnouncement b) =>
              b.createdAt.compareTo(a.createdAt),
        );
      }
    } catch (_) {
      _announcements.clear();
    }
  }

  Future<void> _saveToPrefs() async {
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) return;
    final String encoded = jsonEncode(
      _announcements.map((OskSchoolAnnouncement a) => a.toJson()).toList(),
    );
    await prefs.setString(_storageKey, encoded);
  }

  /// Zastępuje całą listę ogłoszeń szkoły (np. przy odtwarzaniu lub scalaniu kopii zapasowej).
  Future<void> replaceAnnouncements(List<OskSchoolAnnouncement> items) async {
    _announcements
      ..clear()
      ..addAll(items);
    _announcements.sort(
      (OskSchoolAnnouncement a, OskSchoolAnnouncement b) =>
          b.createdAt.compareTo(a.createdAt),
    );
    await _saveToPrefs();
    notifyListeners();
  }

  /// Publikuje nowe ogłoszenie z Panelu Administracyjnego OSK.
  Future<OskSchoolAnnouncement> publishAnnouncement({
    required OskAnnouncementType type,
    required String title,
    required String body,
    DateTime? eventDate,
    String? actionUrl,
    String? actionLabel,
    String? targetGroupName,
    String authorName = 'Biuro OSK',
    String schoolName = '',
    int targetStudentCount = 0,
    DateTime? createdAtOverride,
  }) async {
    final String trimmedTitle = title.trim();
    final String trimmedBody = body.trim();
    if (trimmedTitle.isEmpty) {
      throw ArgumentError.value(title, 'title', 'Tytuł ogłoszenia jest wymagany');
    }
    if (trimmedBody.isEmpty) {
      throw ArgumentError.value(body, 'body', 'Treść ogłoszenia jest wymagana');
    }

    _idCounter++;
    final DateTime now = createdAtOverride ?? DateTime.now();
    final String? normalizedUrl =
        (actionUrl == null || actionUrl.trim().isEmpty)
            ? null
            : actionUrl.trim();
    final String? normalizedActionLabel =
        (actionLabel == null || actionLabel.trim().isEmpty)
            ? null
            : actionLabel.trim();
    final String? normalizedGroup =
        (targetGroupName == null ||
                targetGroupName.trim().isEmpty ||
                targetGroupName.trim().toUpperCase() == 'ALL')
            ? null
            : targetGroupName.trim();

    final OskSchoolAnnouncement announcement = OskSchoolAnnouncement(
      id: 'osk_ann_${now.microsecondsSinceEpoch}_$_idCounter',
      type: type,
      title: trimmedTitle,
      body: trimmedBody,
      eventDate: eventDate,
      actionUrl: normalizedUrl,
      actionLabel: normalizedActionLabel,
      targetGroupName: normalizedGroup,
      authorName: authorName.trim().isEmpty ? 'Biuro OSK' : authorName.trim(),
      schoolName: schoolName.trim(),
      createdAt: now,
      acknowledgedByStudentIds: const <String>[],
      targetStudentCount: targetStudentCount < 0 ? 0 : targetStudentCount,
    );

    _announcements.insert(0, announcement);
    await _saveToPrefs();
    notifyListeners();
    return announcement;
  }

  /// Zapisuje potwierdzenie zapoznania się z ogłoszeniem przez kursanta.
  Future<bool> acknowledgeAnnouncement({
    required String announcementId,
    required String studentId,
  }) async {
    final String normalizedStudentId = studentId.trim();
    if (normalizedStudentId.isEmpty) return false;

    final int index = _announcements.indexWhere(
      (OskSchoolAnnouncement a) => a.id == announcementId,
    );
    if (index == -1) return false;

    final OskSchoolAnnouncement current = _announcements[index];
    if (current.isAcknowledgedBy(normalizedStudentId)) {
      return false;
    }

    final List<String> updatedIds = <String>[
      ...current.acknowledgedByStudentIds,
      normalizedStudentId,
    ];
    _announcements[index] = current.copyWith(
      acknowledgedByStudentIds: updatedIds,
    );
    await _saveToPrefs();
    notifyListeners();
    return true;
  }

  /// Usuwa ogłoszenie z tablicy szkoły jazdy.
  Future<bool> deleteAnnouncement(String announcementId) async {
    final int before = _announcements.length;
    _announcements.removeWhere(
      (OskSchoolAnnouncement a) => a.id == announcementId,
    );
    if (_announcements.length == before) return false;
    await _saveToPrefs();
    notifyListeners();
    return true;
  }

  /// Zwraca nieprzeczytane ogłoszenia dla danego kursanta (z uwzględnieniem grupy).
  List<OskSchoolAnnouncement> unreadForStudent({
    required String studentId,
    String? groupName,
  }) {
    return _announcements.where((OskSchoolAnnouncement a) {
      if (!a.matchesGroup(groupName)) return false;
      return !a.isAcknowledgedBy(studentId);
    }).toList();
  }

  /// Zwraca najnowsze nieprzeczytane ogłoszenie dla banera kursanta.
  OskSchoolAnnouncement? latestUnreadForStudent({
    required String studentId,
    String? groupName,
  }) {
    final List<OskSchoolAnnouncement> unread = unreadForStudent(
      studentId: studentId,
      groupName: groupName,
    );
    return unread.isEmpty ? null : unread.first;
  }

  /// Zasiewa przykładowe ogłoszenia demo, jeśli tablica jest pusta (tryb Live Demo OSK).
  Future<void> seedDemoAnnouncementsIfEmpty({
    String schoolName = 'OSK Expert Warszawa Centrum',
    int totalStudents = 25,
  }) async {
    if (_announcements.isNotEmpty) return;

    final DateTime now = DateTime.now();
    await publishAnnouncement(
      type: OskAnnouncementType.firstAid,
      title: 'Obowiązkowe zajęcia z Pierwszej Pomocy (ratownik medyczny)',
      body:
          'Zapraszamy na zajęcia praktyczne z RKO i postępowania przy wypadku drogowym w sali wykładowej nr 1. Obecność obowiązkowa przed egzaminem wewnętrznym.',
      eventDate: DateTime(now.year, now.month, now.day + 3, 17, 0),
      actionUrl: 'tel:+48221002030',
      actionLabel: 'Potwierdź telefonicznie w biurze',
      authorName: 'Marek Kowalczyk (Kierownik OSK)',
      schoolName: schoolName,
      targetStudentCount: totalStudents,
      createdAtOverride: now.subtract(const Duration(hours: 2)),
    );
  }
}
