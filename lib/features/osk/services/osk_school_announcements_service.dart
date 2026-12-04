import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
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
  OskSchoolAnnouncementsService.forTesting({
    SharedPreferences? prefs,
    OskAnnouncementsRemoteGateway? remoteGateway,
  })  : _prefs = prefs,
        _remoteGateway = remoteGateway {
    if (prefs != null) {
      _loadFromPrefs(prefs);
    }
  }

  SharedPreferences? _prefs;
  OskAnnouncementsRemoteGateway? _remoteGateway;
  final List<OskSchoolAnnouncement> _announcements = <OskSchoolAnnouncement>[];
  int _idCounter = 0;

  String? _boundSchoolId;
  String? _boundUserUid;
  bool _boundIsStaff = false;
  StreamSubscription<List<OskSchoolAnnouncement>>? _remoteSubscription;

  List<OskSchoolAnnouncement> get announcements =>
      List<OskSchoolAnnouncement>.unmodifiable(_announcements);

  String? get boundSchoolId => _boundSchoolId;

  OskAnnouncementsRemoteGateway? get _effectiveGateway {
    if (_remoteGateway != null) return _remoteGateway;
    if (!FirebaseBootstrap.isAvailable) return null;
    return FirestoreOskAnnouncementsGateway();
  }

  Future<void> initialize(SharedPreferences prefs) async {
    _prefs = prefs;
    _loadFromPrefs(prefs);
    notifyListeners();
  }

  /// Podpina serwis pod strumień ogłoszeń `schools/{schoolId}/announcements`
  /// oraz potwierdzeń `acks/{uid}` w czasie rzeczywistym.
  void bindSchool({
    required String schoolId,
    String? userUid,
    bool isStaff = false,
    OskAnnouncementsRemoteGateway? gateway,
  }) {
    final String cleanSchoolId = schoolId.trim().replaceAll('/', '_');
    if (cleanSchoolId.isEmpty) {
      unbindSchool();
      return;
    }

    final String? cleanUid =
        (userUid?.trim().isNotEmpty ?? false) ? userUid!.trim() : null;
    if (gateway != null) {
      _remoteGateway = gateway;
    }

    if (_boundSchoolId == cleanSchoolId &&
        _boundUserUid == cleanUid &&
        _boundIsStaff == isStaff &&
        _remoteSubscription != null) {
      return;
    }

    unbindSchool();
    _boundSchoolId = cleanSchoolId;
    _boundUserUid = cleanUid;
    _boundIsStaff = isStaff;

    final OskAnnouncementsRemoteGateway? activeGateway = _effectiveGateway;
    if (activeGateway == null) {
      return;
    }

    _remoteSubscription = activeGateway
        .watchAnnouncements(
          schoolId: cleanSchoolId,
          isStaff: isStaff,
          userUid: cleanUid,
        )
        .listen(
      (List<OskSchoolAnnouncement> remoteItems) {
        _announcements
          ..clear()
          ..addAll(remoteItems);
        _announcements.sort(
          (OskSchoolAnnouncement a, OskSchoolAnnouncement b) =>
              b.createdAt.compareTo(a.createdAt),
        );
        unawaited(_saveToPrefs());
        notifyListeners();
      },
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.instance.error(
          'OskSchoolAnnouncementsService',
          'Błąd strumienia ogłoszeń OSK ($cleanSchoolId): $error',
        );
      },
    );
  }

  /// Odłącza aktywną subskrypcję Firestore.
  void unbindSchool() {
    final StreamSubscription<List<OskSchoolAnnouncement>>? sub =
        _remoteSubscription;
    _remoteSubscription = null;
    _boundSchoolId = null;
    _boundUserUid = null;
    _boundIsStaff = false;
    if (sub != null) {
      unawaited(sub.cancel());
    }
  }

  @override
  void dispose() {
    unbindSchool();
    super.dispose();
  }

  void resetForTesting({
    SharedPreferences? prefs,
    OskAnnouncementsRemoteGateway? remoteGateway,
  }) {
    unbindSchool();
    _announcements.clear();
    _idCounter = 0;
    _prefs = prefs;
    _remoteGateway = remoteGateway;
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

    final String? schoolId = _boundSchoolId;
    final OskAnnouncementsRemoteGateway? gateway = _effectiveGateway;
    if (schoolId != null && gateway != null) {
      await gateway.publishAnnouncement(
        schoolId: schoolId,
        announcement: announcement,
        authorUid: _boundUserUid,
      );
    }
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

    final String? schoolId = _boundSchoolId;
    final OskAnnouncementsRemoteGateway? gateway = _effectiveGateway;
    if (schoolId != null && gateway != null) {
      await gateway.acknowledgeAnnouncement(
        schoolId: schoolId,
        announcementId: announcementId,
        studentUid: _boundUserUid ?? normalizedStudentId,
      );
    }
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

    final String? schoolId = _boundSchoolId;
    final OskAnnouncementsRemoteGateway? gateway = _effectiveGateway;
    if (schoolId != null && gateway != null) {
      await gateway.deleteAnnouncement(
        schoolId: schoolId,
        announcementId: announcementId,
      );
    }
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
}

/// Abstrakcyjna bramka chmurowa dla ogłoszeń szkoły OSK i potwierdzeń odczytu.
abstract interface class OskAnnouncementsRemoteGateway {
  Stream<List<OskSchoolAnnouncement>> watchAnnouncements({
    required String schoolId,
    required bool isStaff,
    String? userUid,
  });

  Future<void> publishAnnouncement({
    required String schoolId,
    required OskSchoolAnnouncement announcement,
    String? authorUid,
  });

  Future<void> acknowledgeAnnouncement({
    required String schoolId,
    required String announcementId,
    required String studentUid,
  });

  Future<void> deleteAnnouncement({
    required String schoolId,
    required String announcementId,
  });
}

/// Produkcyjna implementacja [OskAnnouncementsRemoteGateway] oparta o Cloud Firestore:
/// - `schools/{schoolId}/announcements/{announcementId}`
/// - `schools/{schoolId}/announcements/{announcementId}/acks/{studentUid}`
class FirestoreOskAnnouncementsGateway implements OskAnnouncementsRemoteGateway {
  final FirebaseFirestore? _injectedFirestore;
  final FirebaseAuth? _injectedAuth;
  final Duration requestTimeout;

  FirestoreOskAnnouncementsGateway({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    this.requestTimeout = const Duration(seconds: 12),
  })  : _injectedFirestore = firestore,
        _injectedAuth = auth;

  FirebaseFirestore? _resolveFirestore() {
    if (_injectedFirestore != null) return _injectedFirestore;
    return FirebaseBootstrap.firestoreOrNull;
  }

  FirebaseAuth? _resolveAuth() {
    if (_injectedAuth != null) return _injectedAuth;
    return FirebaseBootstrap.authOrNull;
  }

  static String _firestoreTypeFor(OskAnnouncementType type) {
    return switch (type) {
      OskAnnouncementType.firstAid => 'urgent',
      OskAnnouncementType.lectureSchedule => 'schedule',
      OskAnnouncementType.extraDrives => 'exam',
      OskAnnouncementType.organizational => 'info',
    };
  }

  static OskAnnouncementType _announcementTypeFromFirestore(String? raw) {
    return switch (raw?.trim()) {
      'urgent' => OskAnnouncementType.firstAid,
      'schedule' => OskAnnouncementType.lectureSchedule,
      'exam' => OskAnnouncementType.extraDrives,
      'info' => OskAnnouncementType.organizational,
      _ => OskAnnouncementType.values
              .where((OskAnnouncementType t) => t.name == raw)
              .firstOrNull ??
          OskAnnouncementType.organizational,
    };
  }

  static String _clip(String input, int maxLen) {
    final String trimmed = input.trim();
    if (trimmed.length <= maxLen) return trimmed;
    return trimmed.substring(0, maxLen);
  }

  @override
  Stream<List<OskSchoolAnnouncement>> watchAnnouncements({
    required String schoolId,
    required bool isStaff,
    String? userUid,
  }) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = schoolId.trim().replaceAll('/', '_');
    if (firestore == null || cleanSchoolId.isEmpty) {
      return const Stream<List<OskSchoolAnnouncement>>.empty();
    }

    final CollectionReference<Map<String, dynamic>> colRef = firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('announcements');

    late final StreamController<List<OskSchoolAnnouncement>> controller;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? listSub;
    final Map<String, StreamSubscription<Object?>> ackSubs =
        <String, StreamSubscription<Object?>>{};
    final Map<String, OskSchoolAnnouncement> byId =
        <String, OskSchoolAnnouncement>{};
    final Map<String, List<String>> acksByAnnouncementId =
        <String, List<String>>{};

    void emitMerged() {
      if (controller.isClosed) return;
      final List<OskSchoolAnnouncement> items = byId.values
          .map(
            (OskSchoolAnnouncement ann) => ann.copyWith(
              acknowledgedByStudentIds: List<String>.unmodifiable(
                acksByAnnouncementId[ann.id] ?? const <String>[],
              ),
            ),
          )
          .toList(growable: false)
        ..sort(
          (OskSchoolAnnouncement a, OskSchoolAnnouncement b) =>
              b.createdAt.compareTo(a.createdAt),
        );
      controller.add(items);
    }

    void attachAckWatcher(
      DocumentReference<Map<String, dynamic>> annRef,
      String annId,
    ) {
      if (ackSubs.containsKey(annId)) return;
      if (isStaff) {
        ackSubs[annId] = annRef.collection('acks').snapshots().listen(
          (QuerySnapshot<Map<String, dynamic>> ackSnap) {
            acksByAnnouncementId[annId] = ackSnap.docs
                .map((QueryDocumentSnapshot<Map<String, dynamic>> d) => d.id)
                .toList(growable: false);
            emitMerged();
          },
          onError: (Object error) {
            AppLogger.instance.info(
              'FirestoreOskAnnouncements',
              'Błąd odczytu potwierdzeń ogłoszenia $annId: $error',
            );
          },
        );
      } else if (userUid != null && userUid.trim().isNotEmpty) {
        final String cleanUid = userUid.trim();
        ackSubs[annId] =
            annRef.collection('acks').doc(cleanUid).snapshots().listen(
          (DocumentSnapshot<Map<String, dynamic>> ackDoc) {
            acksByAnnouncementId[annId] =
                ackDoc.exists ? <String>[cleanUid] : const <String>[];
            emitMerged();
          },
          onError: (Object error) {
            AppLogger.instance.info(
              'FirestoreOskAnnouncements',
              'Błąd odczytu statusu potwierdzenia $annId: $error',
            );
          },
        );
      }
    }

    controller = StreamController<List<OskSchoolAnnouncement>>(
      onListen: () {
        listSub = colRef
            .orderBy('createdAt', descending: true)
            .snapshots()
            .listen(
          (QuerySnapshot<Map<String, dynamic>> snapshot) {
            final Set<String> activeIds = <String>{};
            for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
                in snapshot.docs) {
              final Map<String, Object?> data =
                  Map<String, Object?>.from(doc.data());
              final String id =
                  (data['announcementId'] as String?)?.trim().isNotEmpty == true
                      ? (data['announcementId'] as String).trim()
                      : doc.id;
              activeIds.add(id);

              final Object? rawCreatedAt = data['createdAt'];
              final DateTime createdAt = rawCreatedAt is Timestamp
                  ? rawCreatedAt.toDate()
                  : (DateTime.tryParse(rawCreatedAt?.toString() ?? '') ??
                      DateTime.now());

              final String? targetGroup =
                  (data['targetGroupId'] as String?)?.trim();

              byId[id] = OskSchoolAnnouncement(
                id: id,
                type: _announcementTypeFromFirestore(data['type'] as String?),
                title: (data['title'] as String?) ?? '',
                body: (data['body'] as String?) ?? '',
                targetGroupName: (targetGroup == null || targetGroup.isEmpty)
                    ? null
                    : targetGroup,
                authorName:
                    (data['authorName'] as String?)?.trim().isNotEmpty == true
                        ? (data['authorName'] as String).trim()
                        : 'Biuro OSK',
                schoolName: cleanSchoolId,
                createdAt: createdAt,
                acknowledgedByStudentIds:
                    acksByAnnouncementId[id] ?? const <String>[],
              );
              attachAckWatcher(doc.reference, id);
            }

            final List<String> removedIds = byId.keys
                .where((String key) => !activeIds.contains(key))
                .toList(growable: false);
            for (final String removedId in removedIds) {
              byId.remove(removedId);
              acksByAnnouncementId.remove(removedId);
              final StreamSubscription<Object?>? oldSub =
                  ackSubs.remove(removedId);
              if (oldSub != null) {
                unawaited(oldSub.cancel());
              }
            }
            emitMerged();
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!controller.isClosed) {
              controller.addError(error, stackTrace);
            }
          },
        );
      },
      onCancel: () async {
        await listSub?.cancel();
        for (final StreamSubscription<Object?> sub in ackSubs.values) {
          await sub.cancel();
        }
        ackSubs.clear();
      },
    );

    return controller.stream;
  }

  @override
  Future<void> publishAnnouncement({
    required String schoolId,
    required OskSchoolAnnouncement announcement,
    String? authorUid,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = schoolId.trim().replaceAll('/', '_');
    final String resolvedUid = (authorUid?.trim().isNotEmpty ?? false)
        ? authorUid!.trim()
        : (_resolveAuth()?.currentUser?.uid ?? '');
    if (firestore == null || cleanSchoolId.isEmpty || resolvedUid.isEmpty) {
      return;
    }

    final String? cleanGroup =
        (announcement.targetGroupName?.trim().isNotEmpty ?? false)
            ? _clip(announcement.targetGroupName!, 128)
            : null;

    try {
      await firestore
          .collection('schools')
          .doc(cleanSchoolId)
          .collection('announcements')
          .doc(announcement.id)
          .set(<String, Object?>{
            'announcementId': _clip(announcement.id, 128),
            'title': _clip(announcement.title, 160),
            'body': _clip(announcement.body, 4000),
            'type': _firestoreTypeFor(announcement.type),
            'targetGroupId': cleanGroup,
            'authorUid': _clip(resolvedUid, 128),
            'authorName': _clip(
              announcement.authorName.trim().isEmpty
                  ? 'Biuro OSK'
                  : announcement.authorName,
              120,
            ),
            'pinned': false,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          })
          .timeout(requestTimeout);
    } on FirebaseException catch (error) {
      AppLogger.instance.error(
        'FirestoreOskAnnouncements',
        'Błąd publikacji ogłoszenia ${announcement.id} (${error.code}): ${error.message}',
      );
    } on TimeoutException {
      AppLogger.instance.info(
        'FirestoreOskAnnouncements',
        'Przekroczono czas publikacji ogłoszenia ${announcement.id}.',
      );
    } catch (error) {
      if (!PlatformEnv.isSocketException(error)) {
        AppLogger.instance.info(
          'FirestoreOskAnnouncements',
          'Nie udało się zapisać ogłoszenia zdalnie: $error',
        );
      }
    }
  }

  @override
  Future<void> acknowledgeAnnouncement({
    required String schoolId,
    required String announcementId,
    required String studentUid,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = schoolId.trim().replaceAll('/', '_');
    final String resolvedUid =
        _resolveAuth()?.currentUser?.uid ?? studentUid.trim();
    if (firestore == null ||
        cleanSchoolId.isEmpty ||
        announcementId.trim().isEmpty ||
        resolvedUid.isEmpty) {
      return;
    }

    try {
      await firestore
          .collection('schools')
          .doc(cleanSchoolId)
          .collection('announcements')
          .doc(announcementId.trim())
          .collection('acks')
          .doc(resolvedUid)
          .set(<String, Object?>{
            'uid': _clip(resolvedUid, 128),
            'announcementId': _clip(announcementId, 128),
            'readAt': FieldValue.serverTimestamp(),
          })
          .timeout(requestTimeout);
    } on FirebaseException catch (error) {
      AppLogger.instance.error(
        'FirestoreOskAnnouncements',
        'Błąd zapisu potwierdzenia odczytu (${error.code}): ${error.message}',
      );
    } on TimeoutException {
      AppLogger.instance.info(
        'FirestoreOskAnnouncements',
        'Przekroczono czas potwierdzenia ogłoszenia $announcementId.',
      );
    } catch (error) {
      if (!PlatformEnv.isSocketException(error)) {
        AppLogger.instance.info(
          'FirestoreOskAnnouncements',
          'Nie udało się zapisać potwierdzenia zdalnie: $error',
        );
      }
    }
  }

  @override
  Future<void> deleteAnnouncement({
    required String schoolId,
    required String announcementId,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = schoolId.trim().replaceAll('/', '_');
    if (firestore == null ||
        cleanSchoolId.isEmpty ||
        announcementId.trim().isEmpty) {
      return;
    }

    try {
      await firestore
          .collection('schools')
          .doc(cleanSchoolId)
          .collection('announcements')
          .doc(announcementId.trim())
          .delete()
          .timeout(requestTimeout);
    } on FirebaseException catch (error) {
      AppLogger.instance.error(
        'FirestoreOskAnnouncements',
        'Błąd usuwania ogłoszenia $announcementId (${error.code}): ${error.message}',
      );
    } catch (error) {
      if (!PlatformEnv.isSocketException(error)) {
        AppLogger.instance.info(
          'FirestoreOskAnnouncements',
          'Nie udało się usunąć ogłoszenia zdalnie: $error',
        );
      }
    }
  }
}
