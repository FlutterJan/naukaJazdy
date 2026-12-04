import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/features/osk/data/kiosk_exam_registry_store.dart';
import 'package:nauka_jazdy/features/osk/services/firebase_osk_cloud_backend_adapter.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_auth_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_sync_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_driving_schedule_booking_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Wyjątek rzucany przy próbie nieautoryzowanego dostępu lub naruszenia
/// izolacji danych pomiędzy ośrodkami (`schoolId`).
class OskTenantAccessDeniedException implements Exception {
  final String schoolId;
  final String message;

  const OskTenantAccessDeniedException({
    required this.schoolId,
    required this.message,
  });

  @override
  String toString() =>
      'OskTenantAccessDeniedException(schoolId: $schoolId, message: $message)';
}

/// Lekki opis zarejestrowanego ośrodka / oddziału OSK do przełączania w Panelu.
@immutable
class OskTenantSchoolRecord {
  final String schoolId;
  final String ownerAccountId;
  final String branchName;
  final String city;
  final String managerAccessKeyHash;
  final OskAdminSchoolProfile profile;
  final DateTime createdAt;
  final DateTime updatedAt;

  const OskTenantSchoolRecord({
    required this.schoolId,
    required this.ownerAccountId,
    required this.branchName,
    required this.city,
    required this.managerAccessKeyHash,
    required this.profile,
    required this.createdAt,
    required this.updatedAt,
  });

  OskTenantSchoolRecord copyWith({
    String? schoolId,
    String? ownerAccountId,
    String? branchName,
    String? city,
    String? managerAccessKeyHash,
    OskAdminSchoolProfile? profile,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return OskTenantSchoolRecord(
      schoolId: schoolId ?? this.schoolId,
      ownerAccountId: ownerAccountId ?? this.ownerAccountId,
      branchName: branchName ?? this.branchName,
      city: city ?? this.city,
      managerAccessKeyHash: managerAccessKeyHash ?? this.managerAccessKeyHash,
      profile: profile ?? this.profile,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'schoolId': schoolId,
        'ownerAccountId': ownerAccountId,
        'branchName': branchName,
        'city': city,
        'managerAccessKeyHash': managerAccessKeyHash,
        'profile': _TenantJsonCodec.schoolProfileToJson(profile),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory OskTenantSchoolRecord.fromJson(Map<String, Object?> json) {
    final Object? profileRaw = json['profile'];
    final Map<String, Object?> profileMap = profileRaw is Map
        ? profileRaw.map(
            (Object? k, Object? v) => MapEntry<String, Object?>(
              k.toString(),
              v,
            ),
          )
        : const <String, Object?>{};
    return OskTenantSchoolRecord(
      schoolId: (json['schoolId'] as String?) ?? '',
      ownerAccountId: (json['ownerAccountId'] as String?) ?? '',
      branchName: (json['branchName'] as String?) ?? '',
      city: (json['city'] as String?) ?? '',
      managerAccessKeyHash: (json['managerAccessKeyHash'] as String?) ?? '',
      profile: _TenantJsonCodec.schoolProfileFromJson(profileMap),
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

/// Pełny, ściśle izolowany po `schoolId` pakiet danych pojedynczej szkoły jazdy.
@immutable
class OskTenantDataBundle {
  final String schoolId;
  final List<OskAdminStudentRecord> students;
  final List<OskAdminVoucherRecord> vouchers;
  final List<KioskExamRecord> examProtocols;
  final List<OskInstructorScheduleSlot> scheduleSlots;
  final DateTime updatedAt;
  final int revision;

  const OskTenantDataBundle({
    required this.schoolId,
    this.students = const <OskAdminStudentRecord>[],
    this.vouchers = const <OskAdminVoucherRecord>[],
    this.examProtocols = const <KioskExamRecord>[],
    this.scheduleSlots = const <OskInstructorScheduleSlot>[],
    required this.updatedAt,
    this.revision = 1,
  });

  factory OskTenantDataBundle.empty({required String schoolId}) {
    return OskTenantDataBundle(
      schoolId: schoolId,
      students: const <OskAdminStudentRecord>[],
      vouchers: const <OskAdminVoucherRecord>[],
      examProtocols: const <KioskExamRecord>[],
      scheduleSlots: const <OskInstructorScheduleSlot>[],
      updatedAt: DateTime.now().toUtc(),
      revision: 1,
    );
  }

  OskTenantDataBundle copyWith({
    String? schoolId,
    List<OskAdminStudentRecord>? students,
    List<OskAdminVoucherRecord>? vouchers,
    List<KioskExamRecord>? examProtocols,
    List<OskInstructorScheduleSlot>? scheduleSlots,
    DateTime? updatedAt,
    int? revision,
  }) {
    return OskTenantDataBundle(
      schoolId: schoolId ?? this.schoolId,
      students: List<OskAdminStudentRecord>.unmodifiable(
        students ?? this.students,
      ),
      vouchers: List<OskAdminVoucherRecord>.unmodifiable(
        vouchers ?? this.vouchers,
      ),
      examProtocols: List<KioskExamRecord>.unmodifiable(
        examProtocols ?? this.examProtocols,
      ),
      scheduleSlots: List<OskInstructorScheduleSlot>.unmodifiable(
        scheduleSlots ?? this.scheduleSlots,
      ),
      updatedAt: updatedAt ?? this.updatedAt,
      revision: revision ?? this.revision,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'schoolId': schoolId,
        'students': students
            .map(_TenantJsonCodec.studentToJson)
            .toList(growable: false),
        'vouchers': vouchers
            .map(_TenantJsonCodec.voucherToJson)
            .toList(growable: false),
        'examProtocols': examProtocols
            .map((KioskExamRecord e) => e.toJson())
            .toList(growable: false),
        'scheduleSlots': scheduleSlots
            .map(_TenantJsonCodec.scheduleSlotToJson)
            .toList(growable: false),
        'updatedAt': updatedAt.toIso8601String(),
        'revision': revision,
      };

  factory OskTenantDataBundle.fromJson(
    Map<String, Object?> json, {
    required String expectedSchoolId,
  }) {
    final String payloadSchoolId = (json['schoolId'] as String?) ?? '';
    if (payloadSchoolId != expectedSchoolId) {
      throw OskTenantAccessDeniedException(
        schoolId: expectedSchoolId,
        message:
            'Wykryto niezgodność izolacji tenanta: oczekiwano "$expectedSchoolId", otrzymano "$payloadSchoolId".',
      );
    }

    List<Map<String, Object?>> parseMapList(Object? raw) {
      if (raw is! List) return const <Map<String, Object?>>[];
      return raw
          .whereType<Map>()
          .map(
            (Map item) => item.map(
              (Object? k, Object? v) => MapEntry<String, Object?>(
                k.toString(),
                v,
              ),
            ),
          )
          .toList(growable: false);
    }

    return OskTenantDataBundle(
      schoolId: payloadSchoolId,
      students: List<OskAdminStudentRecord>.unmodifiable(
        parseMapList(json['students']).map(_TenantJsonCodec.studentFromJson),
      ),
      vouchers: List<OskAdminVoucherRecord>.unmodifiable(
        parseMapList(json['vouchers']).map(_TenantJsonCodec.voucherFromJson),
      ),
      examProtocols: List<KioskExamRecord>.unmodifiable(
        parseMapList(json['examProtocols']).map(
          (Map<String, Object?> m) => KioskExamRecord.fromJson(m),
        ),
      ),
      scheduleSlots: List<OskInstructorScheduleSlot>.unmodifiable(
        parseMapList(json['scheduleSlots'])
            .map(_TenantJsonCodec.scheduleSlotFromJson),
      ),
      updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
          DateTime.now().toUtc(),
      revision: (json['revision'] as num?)?.toInt() ?? 1,
    );
  }
}

/// Wynik operacji zapisu i synchronizacji wielodostępnej (`Cloud + Local`).
@immutable
class OskTenantSyncResult {
  final String schoolId;
  final bool savedLocally;
  final OskCloudPushResult? cloudPushResult;
  final DateTime syncedAt;
  final int revision;

  const OskTenantSyncResult({
    required this.schoolId,
    required this.savedLocally,
    required this.cloudPushResult,
    required this.syncedAt,
    required this.revision,
  });

  bool get isSyncedWithCloud => cloudPushResult?.pushed ?? false;
  bool get isQueuedOffline => cloudPushResult?.queuedForRetry ?? false;
}

/// Repozytorium Multi-Tenant dla Ośrodków Szkolenia Kierowców (OSK).
///
/// Zapewnia:
/// - rygorystyczną izolację danych pomiędzy ośrodkami (`schoolId`),
/// - weryfikację klucza dostępowego kierownika ośrodka (SHA-256),
/// - obsługę wielu oddziałów jednego właściciela i błyskawiczne przełączanie,
/// - pełną symetrię działania `Local (0 ms) + Cloud` z użyciem `SharedPreferences`
///   oraz `OskCloudBackendAdapter`.
class OskCloudMultiTenantRepository {
  static const String _registryPrefsKey = 'osk_mt_registry_v1';
  static const String _activeSchoolPrefsKey = 'osk_mt_active_school_id_v1';
  static const String _tenantBundlePrefsPrefix = 'osk_mt_tenant_v1_';
  static const String _accessKeySalt = 'nauka_jazdy_osk_mt_v1';

  static final RegExp _schoolIdPattern = RegExp(r'^[a-z0-9][a-z0-9_-]{2,63}$');

  final SharedPreferences? _prefs;
  final OskCloudBackendAdapter _cloudAdapter;

  final Map<String, OskTenantSchoolRecord> _schoolsById =
      <String, OskTenantSchoolRecord>{};
  final Map<String, OskTenantDataBundle> _bundlesById =
      <String, OskTenantDataBundle>{};
  final Map<String, Future<void>> _pendingCloudSyncs = <String, Future<void>>{};

  final ValueNotifier<String?> activeSchoolIdNotifier =
      ValueNotifier<String?>(null);

  OskCloudMultiTenantRepository({
    SharedPreferences? prefs,
    OskCloudBackendAdapter? cloudAdapter,
  })  : _prefs = prefs,
        _cloudAdapter = cloudAdapter ?? _createDefaultCloudAdapter(prefs: prefs) {
    _hydrateFromLocalStorage();
  }

  static OskCloudBackendAdapter _createDefaultCloudAdapter({
    SharedPreferences? prefs,
  }) {
    if (FirebaseBootstrap.isAvailable) {
      return FirebaseOskCloudBackendAdapter(prefs: prefs);
    }
    return LocalSharedStorageOskCloudAdapter(prefs: prefs);
  }

  String? get activeSchoolId => activeSchoolIdNotifier.value;

  OskCloudBackendAdapter get cloudAdapter => _cloudAdapter;

  /// Normalizuje i waliduje identyfikator szkoły (`schoolId`).
  static String normalizeAndValidateSchoolId(String rawSchoolId) {
    final String normalized = rawSchoolId.trim().toLowerCase();
    if (!_schoolIdPattern.hasMatch(normalized)) {
      throw OskTenantAccessDeniedException(
        schoolId: rawSchoolId,
        message:
            'Nieprawidłowy identyfikator schoolId "$rawSchoolId". Dozwolone znaki: a-z, 0-9, _ oraz - (min. 3 znaki).',
      );
    }
    return normalized;
  }

  static String _hashManagerAccessKey(String schoolId, String accessKey) {
    final String cleanKey = accessKey.trim();
    if (cleanKey.length < 4) {
      throw OskTenantAccessDeniedException(
        schoolId: schoolId,
        message: 'Klucz dostępowy kierownika OSK musi mieć co najmniej 4 znaki.',
      );
    }
    return sha256
        .convert(utf8.encode('$_accessKeySalt::$schoolId::$cleanKey'))
        .toString();
  }

  /// Rejestruje nową szkołę jazdy lub nowy oddział właściciela.
  ///
  /// Jeśli `schoolId` już istnieje i klucz dostępowy jest poprawny, aktualizuje
  /// metadane profilu bez utraty danych tenanta. Próba nadpisania istniejącej
  /// szkoły błędnym kluczem kończy się wyjątkiem [OskTenantAccessDeniedException].
  Future<OskTenantSchoolRecord> registerSchoolTenant({
    required String schoolId,
    required String managerAccessKey,
    required OskAdminSchoolProfile profile,
    String? ownerAccountId,
    String? branchName,
    String? city,
    bool setAsActive = false,
  }) async {
    final String cleanId = normalizeAndValidateSchoolId(schoolId);
    final String resolvedOwner = _resolveOwnerAccountId(ownerAccountId);
    final String keyHash = _hashManagerAccessKey(cleanId, managerAccessKey);
    final DateTime now = DateTime.now().toUtc();

    final OskTenantSchoolRecord? existing = _schoolsById[cleanId];
    if (existing != null && existing.managerAccessKeyHash != keyHash) {
      throw OskTenantAccessDeniedException(
        schoolId: cleanId,
        message:
            'Ośrodek "$cleanId" jest już zarejestrowany z innym kluczem dostępowym kierownika.',
      );
    }

    final OskTenantSchoolRecord record = OskTenantSchoolRecord(
      schoolId: cleanId,
      ownerAccountId: resolvedOwner,
      branchName: (branchName ?? profile.schoolName).trim(),
      city: (city ?? profile.city).trim(),
      managerAccessKeyHash: keyHash,
      profile: profile,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    _schoolsById[cleanId] = record;
    _bundlesById.putIfAbsent(
      cleanId,
      () => OskTenantDataBundle.empty(schoolId: cleanId),
    );

    await _persistRegistry();
    await _persistBundleLocally(_bundlesById[cleanId]!);

    if (setAsActive || activeSchoolIdNotifier.value == null) {
      activeSchoolIdNotifier.value = cleanId;
      await _prefs?.setString(_activeSchoolPrefsKey, cleanId);
    }

    return record;
  }

  /// Weryfikuje dostęp do `schoolId` za pomocą klucza kierownika ośrodka.
  OskTenantSchoolRecord authorizeTenant({
    required String schoolId,
    required String accessKey,
  }) {
    final String cleanId = normalizeAndValidateSchoolId(schoolId);
    final OskTenantSchoolRecord? school = _schoolsById[cleanId];
    if (school == null) {
      throw OskTenantAccessDeniedException(
        schoolId: cleanId,
        message: 'Szkoła jazdy "$cleanId" nie istnieje w repozytorium.',
      );
    }
    final String candidateHash = _hashManagerAccessKey(cleanId, accessKey);
    if (school.managerAccessKeyHash != candidateHash) {
      throw OskTenantAccessDeniedException(
        schoolId: cleanId,
        message:
            'Brak uprawnień do danych ośrodka "$cleanId": nieprawidłowy klucz dostępowy.',
      );
    }
    return school;
  }

  /// Zwraca listę oddziałów przypisanych do właściciela (`ownerAccountId`).
  /// Wymaga klucza dostępowego pasującego do co najmniej jednego oddziału właściciela.
  List<OskTenantSchoolRecord> listBranchesForOwner({
    required String ownerAccountId,
    required String accessKey,
  }) {
    final String cleanOwner = ownerAccountId.trim().toLowerCase();
    if (cleanOwner.isEmpty) {
      return const <OskTenantSchoolRecord>[];
    }
    final List<OskTenantSchoolRecord> branches = _schoolsById.values
        .where((OskTenantSchoolRecord s) => s.ownerAccountId == cleanOwner)
        .toList(growable: false);

    if (branches.isEmpty) {
      return const <OskTenantSchoolRecord>[];
    }

    final bool hasAccess = branches.any((OskTenantSchoolRecord s) {
      try {
        return _hashManagerAccessKey(s.schoolId, accessKey) ==
            s.managerAccessKeyHash;
      } catch (_) {
        return false;
      }
    });

    if (!hasAccess) {
      throw OskTenantAccessDeniedException(
        schoolId: branches.first.schoolId,
        message:
            'Brak autoryzacji do odczytu listy oddziałów właściciela "$cleanOwner".',
      );
    }

    return List<OskTenantSchoolRecord>.unmodifiable(branches);
  }

  /// Przełącza aktywny oddział szkoły jazdy w Panelu OSK (0 ms z pamięci lokalnej).
  Future<OskTenantDataBundle> switchActiveBranch({
    required String schoolId,
    required String accessKey,
  }) async {
    final OskTenantSchoolRecord authorized = authorizeTenant(
      schoolId: schoolId,
      accessKey: accessKey,
    );
    activeSchoolIdNotifier.value = authorized.schoolId;
    await _prefs?.setString(_activeSchoolPrefsKey, authorized.schoolId);
    return _readBundleForAuthorizedTenant(authorized.schoolId);
  }

  /// Zwraca pełny pakiet danych wyłącznie dla zweryfikowanego `schoolId`.
  OskTenantDataBundle getTenantSnapshot({
    required String schoolId,
    required String accessKey,
  }) {
    final OskTenantSchoolRecord authorized = authorizeTenant(
      schoolId: schoolId,
      accessKey: accessKey,
    );
    return _readBundleForAuthorizedTenant(authorized.schoolId);
  }

  /// Zwraca wyłącznie kursantów należących do `schoolId`.
  List<OskAdminStudentRecord> getStudents({
    required String schoolId,
    required String accessKey,
  }) {
    return getTenantSnapshot(schoolId: schoolId, accessKey: accessKey)
        .students;
  }

  /// Zwraca wyłącznie kody voucherów należące do `schoolId`.
  List<OskAdminVoucherRecord> getVouchers({
    required String schoolId,
    required String accessKey,
  }) {
    return getTenantSnapshot(schoolId: schoolId, accessKey: accessKey)
        .vouchers;
  }

  /// Zwraca wyłącznie protokoły egzaminów wewnętrznych należące do `schoolId`.
  List<KioskExamRecord> getExamProtocols({
    required String schoolId,
    required String accessKey,
  }) {
    return getTenantSnapshot(schoolId: schoolId, accessKey: accessKey)
        .examProtocols;
  }

  /// Zwraca wyłącznie grafik jazd praktycznych należący do `schoolId`.
  List<OskInstructorScheduleSlot> getScheduleSlots({
    required String schoolId,
    required String accessKey,
  }) {
    return getTenantSnapshot(schoolId: schoolId, accessKey: accessKey)
        .scheduleSlots;
  }

  /// Dodaje lub aktualizuje kursanta w izolowanym zakresie `schoolId`.
  /// Zapisuje natychmiast lokalnie (0 ms) oraz synchronizuje z adapterem chmurowym.
  Future<OskTenantSyncResult> upsertStudent({
    required String schoolId,
    required String accessKey,
    required OskAdminStudentRecord student,
  }) async {
    final OskTenantSchoolRecord school = authorizeTenant(
      schoolId: schoolId,
      accessKey: accessKey,
    );
    final OskTenantDataBundle current =
        _readBundleForAuthorizedTenant(school.schoolId);

    final List<OskAdminStudentRecord> updated =
        List<OskAdminStudentRecord>.from(current.students);
    final int idx = updated.indexWhere((OskAdminStudentRecord s) => s.id == student.id);
    if (idx >= 0) {
      updated[idx] = student;
    } else {
      updated.add(student);
    }

    return _commitBundleMutation(
      school: school,
      bundle: current.copyWith(
        students: updated,
        updatedAt: DateTime.now().toUtc(),
        revision: current.revision + 1,
      ),
    );
  }

  /// Dodaje lub aktualizuje kod vouchera w izolowanym zakresie `schoolId`.
  Future<OskTenantSyncResult> upsertVoucher({
    required String schoolId,
    required String accessKey,
    required OskAdminVoucherRecord voucher,
  }) async {
    final OskTenantSchoolRecord school = authorizeTenant(
      schoolId: schoolId,
      accessKey: accessKey,
    );
    final OskTenantDataBundle current =
        _readBundleForAuthorizedTenant(school.schoolId);

    final List<OskAdminVoucherRecord> updated =
        List<OskAdminVoucherRecord>.from(current.vouchers);
    final int idx =
        updated.indexWhere((OskAdminVoucherRecord v) => v.code == voucher.code);
    if (idx >= 0) {
      updated[idx] = voucher;
    } else {
      updated.add(voucher);
    }

    return _commitBundleMutation(
      school: school,
      bundle: current.copyWith(
        vouchers: updated,
        updatedAt: DateTime.now().toUtc(),
        revision: current.revision + 1,
      ),
    );
  }

  /// Dodaje protokół egzaminu wewnętrznego wyłącznie do `schoolId`.
  Future<OskTenantSyncResult> addExamProtocol({
    required String schoolId,
    required String accessKey,
    required KioskExamRecord protocol,
  }) async {
    final OskTenantSchoolRecord school = authorizeTenant(
      schoolId: schoolId,
      accessKey: accessKey,
    );
    final OskTenantDataBundle current =
        _readBundleForAuthorizedTenant(school.schoolId);

    final List<KioskExamRecord> updated =
        List<KioskExamRecord>.from(current.examProtocols);
    final int idx = updated.indexWhere((KioskExamRecord p) => p.id == protocol.id);
    if (idx >= 0) {
      updated[idx] = protocol;
    } else {
      updated.insert(0, protocol);
    }

    return _commitBundleMutation(
      school: school,
      bundle: current.copyWith(
        examProtocols: updated,
        updatedAt: DateTime.now().toUtc(),
        revision: current.revision + 1,
      ),
    );
  }

  /// Dodaje lub aktualizuje blok grafiku jazd wyłącznie w `schoolId`.
  Future<OskTenantSyncResult> upsertScheduleSlot({
    required String schoolId,
    required String accessKey,
    required OskInstructorScheduleSlot slot,
  }) async {
    final OskTenantSchoolRecord school = authorizeTenant(
      schoolId: schoolId,
      accessKey: accessKey,
    );
    final OskTenantDataBundle current =
        _readBundleForAuthorizedTenant(school.schoolId);

    final List<OskInstructorScheduleSlot> updated =
        List<OskInstructorScheduleSlot>.from(current.scheduleSlots);
    final int idx =
        updated.indexWhere((OskInstructorScheduleSlot s) => s.id == slot.id);
    if (idx >= 0) {
      updated[idx] = slot;
    } else {
      updated.add(slot);
    }

    return _commitBundleMutation(
      school: school,
      bundle: current.copyWith(
        scheduleSlots: updated,
        updatedAt: DateTime.now().toUtc(),
        revision: current.revision + 1,
      ),
    );
  }

  /// Jawna synchronizacja wybranego tenanta z adapterem chmurowym (`OskCloudBackendAdapter`).
  Future<OskTenantSyncResult> syncTenantWithCloud({
    required String schoolId,
    required String accessKey,
  }) async {
    final OskTenantSchoolRecord school = authorizeTenant(
      schoolId: schoolId,
      accessKey: accessKey,
    );
    final OskTenantDataBundle current =
        _readBundleForAuthorizedTenant(school.schoolId);
    final OskAuthSession session = _buildTenantCloudSession(school);

    final OskCloudSyncSnapshot? remote =
        await _cloudAdapter.fetchRemoteSnapshot(session: session);

    OskTenantDataBundle effectiveBundle = current;
    if (remote != null && remote.oskAccessCode == school.profile.schoolCode) {
      final int remoteRevision = remote.moduleQuizBestScores[0] ?? 0;
      if (remoteRevision > current.revision) {
        effectiveBundle = current.copyWith(
          revision: remoteRevision,
          updatedAt: DateTime.fromMillisecondsSinceEpoch(
            remote.updatedAtMs,
            isUtc: true,
          ),
        );
        _bundlesById[school.schoolId] = effectiveBundle;
        await _persistBundleLocally(effectiveBundle);
      }
    }

    final OskCloudPushResult pushResult = await _pushBundleToCloud(
      school: school,
      bundle: effectiveBundle,
    );
    await _cloudAdapter.flushPendingQueue(session: session);

    return OskTenantSyncResult(
      schoolId: school.schoolId,
      savedLocally: true,
      cloudPushResult: pushResult,
      syncedAt: DateTime.now().toUtc(),
      revision: effectiveBundle.revision,
    );
  }

  /// Czeka na zakończenie ewentualnych operacji chmurowych w tle (przydatne w testach).
  Future<void> waitForPendingSyncs() async {
    if (_pendingCloudSyncs.isEmpty) return;
    await Future.wait<void>(_pendingCloudSyncs.values.toList(growable: false));
  }

  OskTenantDataBundle _readBundleForAuthorizedTenant(String schoolId) {
    final OskTenantDataBundle? cached = _bundlesById[schoolId];
    if (cached != null) {
      return cached;
    }
    final OskTenantDataBundle? fromPrefs = _loadBundleFromPrefs(schoolId);
    if (fromPrefs != null) {
      _bundlesById[schoolId] = fromPrefs;
      return fromPrefs;
    }
    final OskTenantDataBundle empty = OskTenantDataBundle.empty(schoolId: schoolId);
    _bundlesById[schoolId] = empty;
    return empty;
  }

  Future<OskTenantSyncResult> _commitBundleMutation({
    required OskTenantSchoolRecord school,
    required OskTenantDataBundle bundle,
  }) async {
    // 1. Natychmiastowa aktualizacja w pamięci (0 ms opóźnień w UI)
    _bundlesById[school.schoolId] = bundle;

    // 2. Zapis lokalny w SharedPreferences / IndexedDB
    final bool savedLocally = await _persistBundleLocally(bundle);

    // 3. Synchronizacja z adapterem chmurowym (OskCloudBackendAdapter)
    final Future<OskCloudPushResult> pushFuture = _pushBundleToCloud(
      school: school,
      bundle: bundle,
    );
    _pendingCloudSyncs[school.schoolId] = pushFuture.then((_) {
      _pendingCloudSyncs.remove(school.schoolId);
    });
    final OskCloudPushResult pushResult = await pushFuture;

    return OskTenantSyncResult(
      schoolId: school.schoolId,
      savedLocally: savedLocally,
      cloudPushResult: pushResult,
      syncedAt: DateTime.now().toUtc(),
      revision: bundle.revision,
    );
  }

  Future<OskCloudPushResult> _pushBundleToCloud({
    required OskTenantSchoolRecord school,
    required OskTenantDataBundle bundle,
  }) async {
    final OskAuthSession session = _buildTenantCloudSession(school);
    final OskCloudSyncSnapshot snapshot = OskCloudSyncSnapshot(
      studentFullName: school.profile.leadInstructorName,
      pkkNumber: school.profile.registryNumber,
      oskSchoolName: school.profile.schoolName,
      oskAccessCode: school.profile.schoolCode,
      completedSlideIds: <String>{
        'tenant:${school.schoolId}:rev:${bundle.revision}',
      },
      moduleQuizBestScores: <int, int>{
        0: bundle.revision,
        1: bundle.students.length,
        2: bundle.vouchers.length,
      },
      activeStudySecondsPerModule: <int, int>{
        0: bundle.students.fold<int>(
          0,
          (int sum, OskAdminStudentRecord s) =>
              sum + (s.studyHoursCompleted * 3600).round(),
        ),
      },
      updatedAtMs: bundle.updatedAt.millisecondsSinceEpoch,
    );

    return _cloudAdapter.pushMergedSnapshot(
      session: session,
      snapshot: snapshot,
    );
  }

  OskAuthSession _buildTenantCloudSession(OskTenantSchoolRecord school) {
    return OskAuthSession(
      mode: OskAuthMode.b2b2cAuthenticated,
      role: OskUserRole.instructor,
      method: OskAuthMethod.emailAndPin,
      userId: 'tenant_${school.schoolId}',
      displayName: school.profile.leadInstructorName,
      schoolCode: school.profile.schoolCode,
      schoolName: school.profile.schoolName,
      pkkNumber: school.profile.registryNumber,
      deviceId: 'osk_admin_portal_${school.schoolId}',
      authenticatedAt: school.updatedAt,
    );
  }

  static String _resolveOwnerAccountId(String? explicitOwnerAccountId) {
    final String trimmed = (explicitOwnerAccountId ?? '').trim().toLowerCase();
    if (trimmed.isNotEmpty) {
      return trimmed;
    }
    final String? firebaseUid =
        FirebaseBootstrap.authOrNull?.currentUser?.uid.trim().toLowerCase();
    if (firebaseUid != null && firebaseUid.isNotEmpty) {
      return firebaseUid;
    }
    final OskAuthSession session = OskCloudAuthService.instance.currentSession;
    if (session.isAuthenticatedB2b2c && session.userId.trim().isNotEmpty) {
      return session.userId.trim().toLowerCase();
    }
    return '';
  }

  void _hydrateFromLocalStorage() {
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) return;

    final String? rawRegistry = prefs.getString(_registryPrefsKey);
    if (rawRegistry != null && rawRegistry.trim().isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(rawRegistry);
        if (decoded is List) {
          for (final Object? entry in decoded) {
            if (entry is Map) {
              final OskTenantSchoolRecord school =
                  OskTenantSchoolRecord.fromJson(
                entry.map(
                  (Object? k, Object? v) => MapEntry<String, Object?>(
                    k.toString(),
                    v,
                  ),
                ),
              );
              if (school.schoolId.isNotEmpty) {
                _schoolsById[school.schoolId] = school;
                final OskTenantDataBundle? bundle =
                    _loadBundleFromPrefs(school.schoolId);
                if (bundle != null) {
                  _bundlesById[school.schoolId] = bundle;
                }
              }
            }
          }
        }
      } catch (_) {
        // Ignorujemy uszkodzony zapis lokalny przy starcie.
      }
    }

    final String? savedActive = prefs.getString(_activeSchoolPrefsKey);
    if (savedActive != null && _schoolsById.containsKey(savedActive)) {
      activeSchoolIdNotifier.value = savedActive;
    } else if (_schoolsById.isNotEmpty) {
      activeSchoolIdNotifier.value = _schoolsById.keys.first;
    }
  }

  OskTenantDataBundle? _loadBundleFromPrefs(String schoolId) {
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) return null;
    final String? raw = prefs.getString('$_tenantBundlePrefsPrefix$schoolId');
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map) {
        return OskTenantDataBundle.fromJson(
          decoded.map(
            (Object? k, Object? v) => MapEntry<String, Object?>(
              k.toString(),
              v,
            ),
          ),
          expectedSchoolId: schoolId,
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> _persistRegistry() async {
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) return;
    final List<Map<String, Object?>> serialized = _schoolsById.values
        .map((OskTenantSchoolRecord s) => s.toJson())
        .toList(growable: false);
    await prefs.setString(_registryPrefsKey, jsonEncode(serialized));
  }

  Future<bool> _persistBundleLocally(OskTenantDataBundle bundle) async {
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) return true;
    return prefs.setString(
      '$_tenantBundlePrefsPrefix${bundle.schoolId}',
      jsonEncode(bundle.toJson()),
    );
  }
}

/// Wewnętrzny koder JSON dla modeli OSK używanych w repozytorium Multi-Tenant.
class _TenantJsonCodec {
  const _TenantJsonCodec._();

  static Map<String, Object?> schoolProfileToJson(OskAdminSchoolProfile p) {
    return <String, Object?>{
      'schoolCode': p.schoolCode,
      'schoolName': p.schoolName,
      'registryNumber': p.registryNumber,
      'city': p.city,
      'address': p.address,
      'leadInstructorName': p.leadInstructorName,
      'wordCenterName': p.wordCenterName,
      'accentColorHex': p.accentColorHex,
      'availableVouchersCount': p.availableVouchersCount,
      'totalVouchersPool': p.totalVouchersPool,
    };
  }

  static OskAdminSchoolProfile schoolProfileFromJson(Map<String, Object?> m) {
    return OskAdminSchoolProfile(
      schoolCode: (m['schoolCode'] as String?) ?? '',
      schoolName: (m['schoolName'] as String?) ?? '',
      nip: (m['nip'] as String?) ?? '',
      registryNumber: (m['registryNumber'] as String?) ?? '',
      city: (m['city'] as String?) ?? '',
      address: (m['address'] as String?) ?? '',
      leadInstructorName: (m['leadInstructorName'] as String?) ?? '',
      wordCenterName: (m['wordCenterName'] as String?) ?? '',
      accentColorHex: (m['accentColorHex'] as num?)?.toInt() ?? 0xFF2563EB,
      availableVouchersCount:
          (m['availableVouchersCount'] as num?)?.toInt() ?? 0,
      totalVouchersPool: (m['totalVouchersPool'] as num?)?.toInt() ?? 0,
    );
  }

  static Map<String, Object?> studentToJson(OskAdminStudentRecord s) {
    return <String, Object?>{
      'id': s.id,
      'fullName': s.fullName,
      'pkkNumber': s.pkkNumber,
      'phone': s.phone,
      'email': s.email,
      'languageCode': s.languageCode,
      'category': s.category,
      'groupName': s.groupName,
      'completedModules': s.completedModules,
      'totalModules': s.totalModules,
      'studyHoursCompleted': s.studyHoursCompleted,
      'internalExamScore': s.internalExamScore,
      'internalExamAttempts': s.internalExamAttempts,
      'lastActivityDaysAgo': s.lastActivityDaysAgo,
      'firstDriveTomorrow': s.firstDriveTomorrow,
      'weakestTopic': s.weakestTopic,
      'assignedInstructor': s.assignedInstructor,
      'assignedInstructorId': s.assignedInstructorId,
      'enrolledAt': s.enrolledAt.toIso8601String(),
      'accessCode': s.accessCode,
      'topTrapsMastered': s.topTrapsMastered,
      'internalExamUnlocked': s.internalExamUnlocked,
      'internalExamMode': s.internalExamMode,
      'practicalDrivesApproved': s.practicalDrivesApproved,
      'practicalHoursCompleted': s.practicalHoursCompleted,
    };
  }

  static OskAdminStudentRecord studentFromJson(Map<String, Object?> m) {
    return OskAdminStudentRecord(
      id: (m['id'] as String?) ?? '',
      fullName: (m['fullName'] as String?) ?? '',
      pkkNumber: (m['pkkNumber'] as String?) ?? '',
      phone: (m['phone'] as String?) ?? '',
      email: (m['email'] as String?) ?? '',
      languageCode: (m['languageCode'] as String?) ?? 'PL',
      category: (m['category'] as String?) ?? 'B',
      groupName: (m['groupName'] as String?) ?? '',
      completedModules: (m['completedModules'] as num?)?.toInt() ?? 0,
      totalModules: (m['totalModules'] as num?)?.toInt() ?? 15,
      studyHoursCompleted:
          (m['studyHoursCompleted'] as num?)?.toDouble() ?? 0.0,
      internalExamScore: (m['internalExamScore'] as num?)?.toInt(),
      internalExamAttempts: (m['internalExamAttempts'] as num?)?.toInt() ?? 0,
      lastActivityDaysAgo: (m['lastActivityDaysAgo'] as num?)?.toInt() ?? 0,
      firstDriveTomorrow: (m['firstDriveTomorrow'] as bool?) ?? false,
      weakestTopic: (m['weakestTopic'] as String?) ?? '',
      assignedInstructor: (m['assignedInstructor'] as String?) ?? '',
      assignedInstructorId: m['assignedInstructorId'] as String?,
      enrolledAt: DateTime.tryParse((m['enrolledAt'] as String?) ?? '') ??
          DateTime.now(),
      accessCode: m['accessCode'] as String?,
      topTrapsMastered: (m['topTrapsMastered'] as num?)?.toInt(),
      internalExamUnlocked: (m['internalExamUnlocked'] as bool?) ?? false,
      internalExamMode: m['internalExamMode'] as String?,
      practicalDrivesApproved:
          (m['practicalDrivesApproved'] as bool?) ?? false,
      practicalHoursCompleted:
          (m['practicalHoursCompleted'] as num?)?.toDouble() ?? 0.0,
    );
  }

  static Map<String, Object?> voucherToJson(OskAdminVoucherRecord v) {
    return <String, Object?>{
      'code': v.code,
      'category': v.category,
      'durationDays': v.durationDays,
      'groupName': v.groupName,
      'status': v.status.name,
      'createdAt': v.createdAt.toIso8601String(),
      'activatedAt': v.activatedAt?.toIso8601String(),
      'expiresAt': v.expiresAt?.toIso8601String(),
      'assignedStudentName': v.assignedStudentName,
      'assignedStudentPkk': v.assignedStudentPkk,
    };
  }

  static OskAdminVoucherRecord voucherFromJson(Map<String, Object?> m) {
    final String statusName =
        (m['status'] as String?) ?? OskAdminVoucherStatus.free.name;
    final OskAdminVoucherStatus status = OskAdminVoucherStatus.values.firstWhere(
      (OskAdminVoucherStatus s) => s.name == statusName,
      orElse: () => OskAdminVoucherStatus.free,
    );
    return OskAdminVoucherRecord(
      code: (m['code'] as String?) ?? '',
      category: (m['category'] as String?) ?? 'B',
      durationDays: (m['durationDays'] as num?)?.toInt() ?? 180,
      groupName: m['groupName'] as String?,
      status: status,
      createdAt: DateTime.tryParse((m['createdAt'] as String?) ?? '') ??
          DateTime.now(),
      activatedAt: DateTime.tryParse((m['activatedAt'] as String?) ?? ''),
      expiresAt: DateTime.tryParse((m['expiresAt'] as String?) ?? ''),
      assignedStudentName: m['assignedStudentName'] as String?,
      assignedStudentPkk: m['assignedStudentPkk'] as String?,
    );
  }

  static Map<String, Object?> scheduleSlotToJson(OskInstructorScheduleSlot s) {
    return <String, Object?>{
      'id': s.id,
      'instructorId': s.instructorId,
      'instructorName': s.instructorName,
      'vehicleModel': s.vehicleModel,
      'plateNumber': s.plateNumber,
      'date': s.date.toIso8601String(),
      'window': s.window.name,
      'status': s.status.name,
      'studentId': s.studentId,
      'studentName': s.studentName,
      'studentPhone': s.studentPhone,
      'aiDiagnosticNote': s.aiDiagnosticNote,
      'drivenKm': s.drivenKm,
      'progressRating': s.progressRating,
      'practicedSkillIds': s.practicedSkillIds,
      'instructorNextDriveNote': s.instructorNextDriveNote,
      'completedAt': s.completedAt?.toIso8601String(),
    };
  }

  static OskInstructorScheduleSlot scheduleSlotFromJson(
    Map<String, Object?> m,
  ) {
    final String windowName =
        (m['window'] as String?) ?? OskBookingTimeWindow.slot08_10.name;
    final OskBookingTimeWindow window = OskBookingTimeWindow.values.firstWhere(
      (OskBookingTimeWindow w) => w.name == windowName,
      orElse: () => OskBookingTimeWindow.slot08_10,
    );
    final String statusName =
        (m['status'] as String?) ?? OskInstructorSlotStatus.free.name;
    final OskInstructorSlotStatus status =
        OskInstructorSlotStatus.values.firstWhere(
      (OskInstructorSlotStatus st) => st.name == statusName,
      orElse: () => OskInstructorSlotStatus.free,
    );
    final List<String> skillIds = (m['practicedSkillIds'] is List)
        ? (m['practicedSkillIds'] as List<Object?>)
            .whereType<String>()
            .toList(growable: false)
        : const <String>[];
    return OskInstructorScheduleSlot(
      id: (m['id'] as String?) ?? '',
      instructorId: (m['instructorId'] as String?) ?? '',
      instructorName: (m['instructorName'] as String?) ?? '',
      vehicleModel: (m['vehicleModel'] as String?) ?? '',
      plateNumber: (m['plateNumber'] as String?) ?? '',
      date: DateTime.tryParse((m['date'] as String?) ?? '') ?? DateTime.now(),
      window: window,
      status: status,
      studentId: m['studentId'] as String?,
      studentName: m['studentName'] as String?,
      studentPhone: m['studentPhone'] as String?,
      aiDiagnosticNote: m['aiDiagnosticNote'] as String?,
      drivenKm: (m['drivenKm'] as num?)?.toInt(),
      progressRating: (m['progressRating'] as num?)?.toInt(),
      practicedSkillIds: skillIds,
      instructorNextDriveNote: m['instructorNextDriveNote'] as String?,
      completedAt: DateTime.tryParse((m['completedAt'] as String?) ?? ''),
    );
  }
}

/// Provider Riverpod dla wielodostępnego repozytorium OSK (`Cloud + Local`).
final Provider<OskCloudMultiTenantRepository>
    oskCloudMultiTenantRepositoryProvider =
    Provider<OskCloudMultiTenantRepository>((Ref ref) {
  final SharedPreferences? prefs = ref.watch(sharedPreferencesProvider);
  final OskCloudBackendAdapter cloudAdapter = FirebaseBootstrap.isAvailable
      ? FirebaseOskCloudBackendAdapter(prefs: prefs)
      : LocalSharedStorageOskCloudAdapter(prefs: prefs);
  return OskCloudMultiTenantRepository(
    prefs: prefs,
    cloudAdapter: cloudAdapter,
  );
});
