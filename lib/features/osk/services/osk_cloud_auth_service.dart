import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tryb działania aplikacji względem konta chmurowego.
enum OskAuthMode {
  /// Domyślny tryb B2C (App Store / Google Play): brak wymogu rejestracji i logowania.
  b2cAnonymous,

  /// Tryb B2B2C (Kursant OSK / Instruktor / Web): zalogowana sesja wielourządzeniowa.
  b2b2cAuthenticated;

  static OskAuthMode fromString(String? value) {
    return switch (value) {
      'b2b2cAuthenticated' => OskAuthMode.b2b2cAuthenticated,
      _ => OskAuthMode.b2cAnonymous,
    };
  }
}

/// Rola użytkownika w ekosystemie OSK.
enum OskUserRole {
  guest,
  student,
  instructor;

  static OskUserRole fromString(String? value) {
    return switch (value) {
      'student' => OskUserRole.student,
      'instructor' || 'owner' => OskUserRole.instructor,
      _ => OskUserRole.guest,
    };
  }
}

/// Metoda uwierzytelnienia użyta do nawiązania sesji.
enum OskAuthMethod {
  none,
  anonymous,
  schoolCode,
  emailAndPin,
  emailAndPassword,
  devicePairingCode;

  static OskAuthMethod fromString(String? value) {
    return switch (value) {
      'anonymous' => OskAuthMethod.anonymous,
      'schoolCode' => OskAuthMethod.schoolCode,
      'emailAndPin' => OskAuthMethod.emailAndPin,
      'emailAndPassword' => OskAuthMethod.emailAndPassword,
      'devicePairingCode' => OskAuthMethod.devicePairingCode,
      _ => OskAuthMethod.none,
    };
  }
}

/// Niezmienny model aktywnej sesji użytkownika (B2C lub B2B2C).
@immutable
class OskAuthSession {
  final OskAuthMode mode;
  final OskUserRole role;
  final OskAuthMethod method;
  final String userId;
  final String displayName;
  final String? email;
  final String? schoolCode;
  final String? schoolName;
  final String? pkkNumber;
  final String? accessToken;
  final String? refreshToken;
  final String deviceId;
  final DateTime? authenticatedAt;
  final DateTime? expiresAt;

  const OskAuthSession({
    required this.mode,
    required this.role,
    required this.method,
    required this.userId,
    required this.displayName,
    this.email,
    this.schoolCode,
    this.schoolName,
    this.pkkNumber,
    this.accessToken,
    this.refreshToken,
    required this.deviceId,
    this.authenticatedAt,
    this.expiresAt,
  });

  /// Domyślna sesja B2C bez wymogu rejestracji (oparta na UID Firebase lub lokalnym ID urządzenia).
  factory OskAuthSession.b2cAnonymous({
    String? userId,
    String? deviceId,
  }) {
    final String resolvedDeviceId =
        (deviceId != null && deviceId.trim().isNotEmpty)
            ? deviceId.trim()
            : 'unassigned_device';
    final String resolvedUserId =
        (userId != null && userId.trim().isNotEmpty)
            ? userId.trim()
            : 'anon_${OskCloudAuthService._shortHash(resolvedDeviceId)}';
    return OskAuthSession(
      mode: OskAuthMode.b2cAnonymous,
      role: OskUserRole.guest,
      method: OskAuthMethod.anonymous,
      userId: resolvedUserId,
      displayName: 'Kursant',
      deviceId: resolvedDeviceId,
    );
  }

  bool get isB2cAnonymous => mode == OskAuthMode.b2cAnonymous;

  bool get isExpired =>
      expiresAt != null && DateTime.now().isAfter(expiresAt!);

  bool get isAuthenticatedB2b2c =>
      mode == OskAuthMode.b2b2cAuthenticated && !isExpired;

  bool get isInstructor =>
      isAuthenticatedB2b2c && role == OskUserRole.instructor;

  OskAuthSession copyWith({
    OskAuthMode? mode,
    OskUserRole? role,
    OskAuthMethod? method,
    String? userId,
    String? displayName,
    String? email,
    String? schoolCode,
    String? schoolName,
    String? pkkNumber,
    String? accessToken,
    String? refreshToken,
    String? deviceId,
    DateTime? authenticatedAt,
    DateTime? expiresAt,
  }) {
    return OskAuthSession(
      mode: mode ?? this.mode,
      role: role ?? this.role,
      method: method ?? this.method,
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      schoolCode: schoolCode ?? this.schoolCode,
      schoolName: schoolName ?? this.schoolName,
      pkkNumber: pkkNumber ?? this.pkkNumber,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      deviceId: deviceId ?? this.deviceId,
      authenticatedAt: authenticatedAt ?? this.authenticatedAt,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'mode': mode.name,
        'role': role.name,
        'method': method.name,
        'userId': userId,
        'displayName': displayName,
        if (email != null) 'email': email,
        if (schoolCode != null) 'schoolCode': schoolCode,
        if (schoolName != null) 'schoolName': schoolName,
        if (pkkNumber != null) 'pkkNumber': pkkNumber,
        if (accessToken != null) 'accessToken': accessToken,
        if (refreshToken != null) 'refreshToken': refreshToken,
        'deviceId': deviceId,
        if (authenticatedAt != null)
          'authenticatedAt': authenticatedAt!.toIso8601String(),
        if (expiresAt != null) 'expiresAt': expiresAt!.toIso8601String(),
      };

  factory OskAuthSession.fromJson(Map<String, dynamic> json) {
    final String parsedDeviceId =
        (json['deviceId'] as String?)?.trim().isNotEmpty == true
            ? (json['deviceId'] as String).trim()
            : 'unassigned_device';
    final String parsedUserId =
        (json['userId'] as String?)?.trim().isNotEmpty == true
            ? (json['userId'] as String).trim()
            : 'anon_${OskCloudAuthService._shortHash(parsedDeviceId)}';
    return OskAuthSession(
      mode: OskAuthMode.fromString(json['mode'] as String?),
      role: OskUserRole.fromString(json['role'] as String?),
      method: OskAuthMethod.fromString(json['method'] as String?),
      userId: parsedUserId,
      displayName: (json['displayName'] as String?) ?? 'Kursant',
      email: json['email'] as String?,
      schoolCode: json['schoolCode'] as String?,
      schoolName: json['schoolName'] as String?,
      pkkNumber: json['pkkNumber'] as String?,
      accessToken: json['accessToken'] as String?,
      refreshToken: json['refreshToken'] as String?,
      deviceId: parsedDeviceId,
      authenticatedAt: json['authenticatedAt'] is String
          ? DateTime.tryParse(json['authenticatedAt'] as String)
          : null,
      expiresAt: json['expiresAt'] is String
          ? DateTime.tryParse(json['expiresAt'] as String)
          : null,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OskAuthSession &&
        other.mode == mode &&
        other.role == role &&
        other.method == method &&
        other.userId == userId &&
        other.displayName == displayName &&
        other.email == email &&
        other.schoolCode == schoolCode &&
        other.schoolName == schoolName &&
        other.pkkNumber == pkkNumber &&
        other.accessToken == accessToken &&
        other.refreshToken == refreshToken &&
        other.deviceId == deviceId &&
        other.authenticatedAt == authenticatedAt &&
        other.expiresAt == expiresAt;
  }

  @override
  int get hashCode => Object.hash(
        mode,
        role,
        method,
        userId,
        displayName,
        email,
        schoolCode,
        schoolName,
        pkkNumber,
        accessToken,
        refreshToken,
        deviceId,
        authenticatedAt,
        expiresAt,
      );
}

/// Wynik operacji logowania, rejestracji lub parowania urządzeń.
@immutable
class OskAuthResult {
  final bool success;
  final OskAuthSession session;
  final String? errorMessagePl;
  final String? errorCode;

  const OskAuthResult._({
    required this.success,
    required this.session,
    this.errorMessagePl,
    this.errorCode,
  });

  factory OskAuthResult.ok(OskAuthSession session) {
    return OskAuthResult._(success: true, session: session);
  }

  factory OskAuthResult.failure({
    required OskAuthSession currentSession,
    required String errorMessagePl,
    required String errorCode,
  }) {
    return OskAuthResult._(
      success: false,
      session: currentSession,
      errorMessagePl: errorMessagePl,
      errorCode: errorCode,
    );
  }
}

/// Wygenerowany 6-cyfrowy kod parowania urządzeń do przeniesienia sesji.
@immutable
class OskDevicePairingTicket {
  final String code;
  final OskAuthSession sessionSnapshot;
  final DateTime expiresAt;

  const OskDevicePairingTicket({
    required this.code,
    required this.sessionSnapshot,
    required this.expiresAt,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'code': code,
        'sessionSnapshot': sessionSnapshot.toJson(),
        'expiresAt': expiresAt.toIso8601String(),
      };

  factory OskDevicePairingTicket.fromJson(Map<String, dynamic> json) {
    return OskDevicePairingTicket(
      code: (json['code'] as String?) ?? '',
      sessionSnapshot: OskAuthSession.fromJson(
        (json['sessionSnapshot'] as Map<String, dynamic>?) ??
            const <String, dynamic>{},
      ),
      expiresAt: DateTime.tryParse((json['expiresAt'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

/// Informacja o aktywnym członkostwie użytkownika w szkole OSK (`collectionGroup('members')`).
@immutable
class OskCloudSchoolMembership {
  final String schoolId;
  final String role;
  final String? assignedInstructorId;
  final String? displayName;
  final String? email;
  final bool active;

  const OskCloudSchoolMembership({
    required this.schoolId,
    required this.role,
    this.assignedInstructorId,
    this.displayName,
    this.email,
    required this.active,
  });
}

/// Serwis zarządzający sesjami B2C i B2B2C w oparciu o Firebase Auth
/// (`signInAnonymously`, `signInWithEmailAndPassword`, `createUserWithEmailAndPassword`,
/// `linkWithCredential`) z bezpiecznym trybem offline dla testów jednostkowych,
/// gdy `FirebaseBootstrap.isAvailable == false`.
class OskCloudAuthService {
  static const String sessionStorageKey = 'osk_cloud_auth_session_v1';
  static const String deviceIdStorageKey = 'osk_cloud_device_id_v1';
  static const String pairingTicketsStorageKey = 'osk_cloud_pairing_tickets_v1';
  static const Duration _authRequestTimeout = Duration(seconds: 12);

  static final RegExp schoolCodeRegex = RegExp(r'^OSK-[A-Z0-9]{4}-[A-Z0-9]{4}$');
  static final RegExp emailRegex =
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$', caseSensitive: false);
  static final RegExp pairingCodeRegex = RegExp(r'^\d{6}$');

  static final OskCloudAuthService instance = OskCloudAuthService._internal();

  factory OskCloudAuthService() => instance;

  OskCloudAuthService._internal({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _injectedAuth = firebaseAuth,
        _injectedFirestore = firestore,
        _queryMemberDocsOverride = null,
        _deviceId = _generateDeviceId(),
        sessionNotifier = ValueNotifier<OskAuthSession>(
          OskAuthSession.b2cAnonymous(),
        ) {
    sessionNotifier.value = OskAuthSession.b2cAnonymous(deviceId: _deviceId);
  }

  /// Izolowana instancja do testów jednostkowych i widżetowych.
  @visibleForTesting
  OskCloudAuthService.detached({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
    Future<List<({String schoolId, Map<String, dynamic> data})>> Function(
      String uid,
    )? queryMemberDocsOverride,
  })  : _injectedAuth = firebaseAuth,
        _injectedFirestore = firestore,
        _queryMemberDocsOverride = queryMemberDocsOverride,
        _deviceId = _generateDeviceId(),
        sessionNotifier = ValueNotifier<OskAuthSession>(
          OskAuthSession.b2cAnonymous(),
        ) {
    sessionNotifier.value = OskAuthSession.b2cAnonymous(deviceId: _deviceId);
  }

  final FirebaseAuth? _injectedAuth;
  final FirebaseFirestore? _injectedFirestore;
  final Future<List<({String schoolId, Map<String, dynamic> data})>> Function(
    String uid,
  )? _queryMemberDocsOverride;
  final ValueNotifier<OskAuthSession> sessionNotifier;
  final Map<String, OskDevicePairingTicket> _pairingTickets =
      <String, OskDevicePairingTicket>{};

  StreamSubscription<User?>? _authStateSubscription;
  SharedPreferences? _loadedPrefs;
  String? _lastRawSessionJson;
  bool _isInitialized = false;
  String _deviceId;

  bool get isInitialized => _isInitialized;
  OskAuthSession get currentSession => sessionNotifier.value;
  String get deviceId => _deviceId;

  FirebaseAuth? _resolveAuth() {
    if (_injectedAuth != null) {
      return _injectedAuth;
    }
    return FirebaseBootstrap.authOrNull;
  }

  FirebaseFirestore? _resolveFirestore() {
    if (_injectedFirestore != null) {
      return _injectedFirestore;
    }
    return FirebaseBootstrap.firestoreOrNull;
  }

  Future<void> ensureInitialized({SharedPreferences? prefs}) async {
    final SharedPreferences resolvedPrefs =
        prefs ?? await SharedPreferences.getInstance();
    syncFromPrefs(resolvedPrefs);
    await _ensureFirebaseSessionInitialized();
  }

  void syncFromPrefs(SharedPreferences prefs) {
    final String? storedDeviceId = prefs.getString(deviceIdStorageKey);
    if (storedDeviceId != null && storedDeviceId.trim().isNotEmpty) {
      _deviceId = storedDeviceId.trim();
    } else {
      _deviceId = _generateDeviceId();
      unawaited(prefs.setString(deviceIdStorageKey, _deviceId));
    }

    final String? raw = prefs.getString(sessionStorageKey);
    if (_isInitialized &&
        identical(_loadedPrefs, prefs) &&
        _lastRawSessionJson == raw) {
      return;
    }

    _loadedPrefs = prefs;
    _lastRawSessionJson = raw;
    _loadPairingTicketsFromPrefs(prefs);

    if (raw == null || raw.trim().isEmpty) {
      sessionNotifier.value = _buildInitialB2cSession();
      _isInitialized = true;
      return;
    }

    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final OskAuthSession parsed = OskAuthSession.fromJson(decoded);
        sessionNotifier.value = parsed.isExpired
            ? _buildInitialB2cSession()
            : parsed;
      } else {
        sessionNotifier.value = _buildInitialB2cSession();
      }
    } catch (_) {
      sessionNotifier.value = _buildInitialB2cSession();
    }

    _isInitialized = true;
  }

  OskAuthSession _buildInitialB2cSession() {
    final User? firebaseUser = _resolveAuth()?.currentUser;
    if (firebaseUser != null && firebaseUser.uid.trim().isNotEmpty) {
      return OskAuthSession.b2cAnonymous(
        userId: firebaseUser.uid.trim(),
        deviceId: _deviceId,
      );
    }
    return OskAuthSession.b2cAnonymous(deviceId: _deviceId);
  }

  Future<void> _ensureFirebaseSessionInitialized() async {
    final FirebaseAuth? auth = _resolveAuth();
    if (auth == null) {
      return;
    }

    _authStateSubscription ??= auth.authStateChanges().listen(
      (User? user) {
        if (user != null) {
          unawaited(_syncSessionFromFirebaseUser(user));
        }
      },
      onError: (Object error) {
        AppLogger.instance.info(
          'OskCloudAuthService',
          'Błąd strumienia authStateChanges: $error',
        );
      },
    );

    User? user = auth.currentUser;
    if (user == null) {
      try {
        final UserCredential credential =
            await auth.signInAnonymously().timeout(const Duration(seconds: 6));
        user = credential.user;
      } on FirebaseAuthException catch (error) {
        AppLogger.instance.info(
          'OskCloudAuthService',
          'Anonimowe logowanie FirebaseAuth nieudane (${error.code}): ${error.message}',
        );
      } on TimeoutException {
        AppLogger.instance.info(
          'OskCloudAuthService',
          'Przekroczono czas anonimowego logowania FirebaseAuth (tryb offline).',
        );
      } catch (error) {
        AppLogger.instance.info(
          'OskCloudAuthService',
          'Fallback do sesji offline: $error',
        );
      }
    }

    if (user != null) {
      await _syncSessionFromFirebaseUser(user);
    }
  }

  Future<void> _syncSessionFromFirebaseUser(User user) async {
    final String uid = user.uid.trim();
    if (uid.isEmpty) {
      return;
    }
    final String? idToken = await _safeGetIdToken(user);
    final OskAuthSession current = currentSession;
    final DateTime now = DateTime.now();

    if (user.isAnonymous) {
      if (current.isAuthenticatedB2b2c &&
          current.method == OskAuthMethod.schoolCode) {
        await _commitSession(
          current.copyWith(
            userId: uid,
            accessToken: idToken ?? current.accessToken,
            deviceId: _deviceId,
          ),
        );
      } else {
        await _commitSession(
          OskAuthSession.b2cAnonymous(
            userId: uid,
            deviceId: _deviceId,
          ).copyWith(accessToken: idToken),
        );
      }
      return;
    }

    final String resolvedEmail =
        (user.email ?? current.email ?? '').trim().toLowerCase();
    final String resolvedName = (user.displayName ?? '').trim().isNotEmpty
        ? user.displayName!.trim()
        : (current.userId == uid && current.displayName.trim().isNotEmpty
            ? current.displayName
            : (resolvedEmail.isNotEmpty
                ? resolvedEmail.split('@').first
                : 'Użytkownik OSK'));

    final OskAuthSession next = current.copyWith(
      mode: OskAuthMode.b2b2cAuthenticated,
      role: current.role == OskUserRole.guest ? OskUserRole.student : current.role,
      method: current.method == OskAuthMethod.none ||
              current.method == OskAuthMethod.anonymous
          ? OskAuthMethod.emailAndPassword
          : current.method,
      userId: uid,
      displayName: resolvedName,
      email: resolvedEmail.isEmpty ? null : resolvedEmail,
      accessToken: idToken ?? current.accessToken,
      deviceId: _deviceId,
      authenticatedAt: current.authenticatedAt ?? now,
      expiresAt: current.expiresAt ?? now.add(const Duration(days: 90)),
    );
    await _commitSession(next);
  }

  /// Zapewnia anonimową sesję B2C w Firebase Auth (lub bezpieczną sesję offline w testach).
  Future<OskAuthResult> signInAnonymously() async {
    final FirebaseAuth? auth = _resolveAuth();
    if (auth == null) {
      final OskAuthSession offlineSession =
          OskAuthSession.b2cAnonymous(deviceId: _deviceId);
      await _commitSession(offlineSession);
      return OskAuthResult.ok(offlineSession);
    }

    try {
      User? user = auth.currentUser;
      if (user == null) {
        final UserCredential credential =
            await auth.signInAnonymously().timeout(_authRequestTimeout);
        user = credential.user;
      }
      if (user == null) {
        return OskAuthResult.failure(
          currentSession: currentSession,
          errorCode: 'anonymous_signin_failed',
          errorMessagePl: 'Nie udało się utworzyć anonimowej sesji B2C.',
        );
      }
      await _syncSessionFromFirebaseUser(user);
      return OskAuthResult.ok(currentSession);
    } on FirebaseAuthException catch (error) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: error.code,
        errorMessagePl: _mapFirebaseAuthError(error),
      );
    } on TimeoutException {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'timeout',
        errorMessagePl: 'Przekroczono czas połączenia z Firebase Auth.',
      );
    }
  }

  /// Normalizuje kod szkoły jazdy do formatu `OSK-XXXX-XXXX`.
  static String normalizeSchoolCode(String raw) {
    final String cleaned = raw.trim().toUpperCase().replaceAll(' ', '');
    if (cleaned.startsWith('OSK-') || cleaned.length != 11) {
      return cleaned;
    }
    if (cleaned.startsWith('OSK')) {
      return 'OSK-${cleaned.substring(3, 7)}-${cleaned.substring(7, 11)}';
    }
    return cleaned;
  }

  /// Logowanie kodem ze szkoły jazdy (`OSK-XXXX-XXXX`).
  Future<OskAuthResult> signInWithSchoolCode({
    required String schoolCode,
    String? studentName,
    String? pkkNumber,
    String? schoolName,
  }) async {
    final String normalizedCode = normalizeSchoolCode(schoolCode);
    if (!schoolCodeRegex.hasMatch(normalizedCode)) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'invalid_school_code',
        errorMessagePl:
            'Nieprawidłowy format kodu szkoły jazdy. Wymagany format: OSK-XXXX-XXXX.',
      );
    }

    final DateTime now = DateTime.now();
    final String resolvedName = (studentName ?? '').trim().isNotEmpty
        ? studentName!.trim()
        : 'Kursant OSK';

    String resolvedUid = 'osk_${_shortHash(normalizedCode)}';
    String? idToken;

    final FirebaseAuth? auth = _resolveAuth();
    if (auth != null) {
      try {
        User? user = auth.currentUser;
        if (user == null) {
          final UserCredential credential =
              await auth.signInAnonymously().timeout(_authRequestTimeout);
          user = credential.user;
        }
        if (user != null && user.uid.trim().isNotEmpty) {
          resolvedUid = user.uid.trim();
          idToken = await _safeGetIdToken(user);
        }
      } on FirebaseAuthException catch (error) {
        return OskAuthResult.failure(
          currentSession: currentSession,
          errorCode: error.code,
          errorMessagePl: _mapFirebaseAuthError(error),
        );
      } on TimeoutException {
        return OskAuthResult.failure(
          currentSession: currentSession,
          errorCode: 'timeout',
          errorMessagePl: 'Przekroczono czas połączenia z Firebase Auth.',
        );
      }
    }

    final OskAuthSession next = OskAuthSession(
      mode: OskAuthMode.b2b2cAuthenticated,
      role: OskUserRole.student,
      method: OskAuthMethod.schoolCode,
      userId: resolvedUid,
      displayName: resolvedName,
      schoolCode: normalizedCode,
      schoolName: (schoolName ?? '').trim().isNotEmpty
          ? schoolName!.trim()
          : 'Ośrodek Szkolenia Kierowców ($normalizedCode)',
      pkkNumber: (pkkNumber ?? '').trim().isNotEmpty ? pkkNumber!.trim() : null,
      accessToken: idToken,
      deviceId: _deviceId,
      authenticatedAt: now,
      expiresAt: now.add(const Duration(days: 90)),
    );

    await _commitSession(next);
    return OskAuthResult.ok(next);
  }

  /// Logowanie przez `FirebaseAuth.signInWithEmailAndPassword`.
  Future<OskAuthResult> signInWithEmailAndPassword({
    required String email,
    required String password,
    OskUserRole role = OskUserRole.student,
    String? schoolCode,
    String? displayName,
  }) async {
    final String normalizedEmail = email.trim().toLowerCase();
    if (!emailRegex.hasMatch(normalizedEmail)) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'invalid_email',
        errorMessagePl: 'Podaj poprawny adres e-mail.',
      );
    }

    if (password.length < 6) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'weak_password',
        errorMessagePl: 'Hasło musi mieć co najmniej 6 znaków.',
      );
    }

    String? normalizedSchoolCode;
    if (schoolCode != null && schoolCode.trim().isNotEmpty) {
      normalizedSchoolCode = normalizeSchoolCode(schoolCode);
      if (!schoolCodeRegex.hasMatch(normalizedSchoolCode)) {
        return OskAuthResult.failure(
          currentSession: currentSession,
          errorCode: 'invalid_school_code',
          errorMessagePl:
              'Nieprawidłowy format kodu szkoły jazdy (OSK-XXXX-XXXX).',
        );
      }
    }

    final FirebaseAuth? auth = _resolveAuth();
    if (auth == null) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'firebase_auth_unavailable',
        errorMessagePl:
            'Usługa Firebase Auth nie jest aktywna w tym środowisku.',
      );
    }

    try {
      final UserCredential credential = await auth
          .signInWithEmailAndPassword(
            email: normalizedEmail,
            password: password,
          )
          .timeout(_authRequestTimeout);

      final User? user = credential.user;
      if (user == null) {
        return OskAuthResult.failure(
          currentSession: currentSession,
          errorCode: 'null_user',
          errorMessagePl: 'Logowanie nie zwróciło profilu użytkownika.',
        );
      }

      return await _finalizeAuthenticatedUser(
        user: user,
        fallbackEmail: normalizedEmail,
        role: role,
        schoolCode: normalizedSchoolCode,
        displayName: displayName,
      );
    } on FirebaseAuthException catch (error) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: error.code,
        errorMessagePl: _mapFirebaseAuthError(error),
      );
    } on TimeoutException {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'timeout',
        errorMessagePl: 'Przekroczono czas połączenia z Firebase Auth.',
      );
    } catch (error) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'auth_error',
        errorMessagePl: 'Błąd logowania: $error',
      );
    }
  }

  /// Rejestracja nowego konta e-mail + hasło. Jeśli użytkownik posiada aktywną
  /// sesję anonimową B2C, scala ją bezpiecznie przez `linkWithCredential`.
  Future<OskAuthResult> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
    OskUserRole role = OskUserRole.student,
    String? schoolCode,
    bool linkIfAnonymous = true,
  }) async {
    final String normalizedEmail = email.trim().toLowerCase();
    if (!emailRegex.hasMatch(normalizedEmail)) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'invalid_email',
        errorMessagePl: 'Podaj poprawny adres e-mail.',
      );
    }

    if (password.length < 6) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'weak_password',
        errorMessagePl: 'Hasło musi mieć co najmniej 6 znaków.',
      );
    }

    String? normalizedSchoolCode;
    if (schoolCode != null && schoolCode.trim().isNotEmpty) {
      normalizedSchoolCode = normalizeSchoolCode(schoolCode);
      if (!schoolCodeRegex.hasMatch(normalizedSchoolCode)) {
        return OskAuthResult.failure(
          currentSession: currentSession,
          errorCode: 'invalid_school_code',
          errorMessagePl:
              'Nieprawidłowy format kodu szkoły jazdy (OSK-XXXX-XXXX).',
        );
      }
    }

    final FirebaseAuth? auth = _resolveAuth();
    if (auth == null) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'firebase_auth_unavailable',
        errorMessagePl:
            'Rejestracja konta wymaga aktywnego połączenia z Firebase Auth.',
      );
    }

    try {
      final User? currentUser = auth.currentUser;
      final UserCredential credential;
      if (linkIfAnonymous &&
          currentUser != null &&
          currentUser.isAnonymous) {
        final AuthCredential emailCredential = EmailAuthProvider.credential(
          email: normalizedEmail,
          password: password,
        );
        credential = await currentUser
            .linkWithCredential(emailCredential)
            .timeout(_authRequestTimeout);
      } else {
        credential = await auth
            .createUserWithEmailAndPassword(
              email: normalizedEmail,
              password: password,
            )
            .timeout(_authRequestTimeout);
      }

      final User? user = credential.user;
      if (user == null) {
        return OskAuthResult.failure(
          currentSession: currentSession,
          errorCode: 'null_user',
          errorMessagePl: 'Rejestracja nie zwróciła profilu użytkownika.',
        );
      }

      final String cleanDisplayName = (displayName ?? '').trim();
      if (cleanDisplayName.isNotEmpty) {
        try {
          await user.updateDisplayName(cleanDisplayName);
        } catch (_) {
          // Aktualizacja nazwy profilu jest opcjonalna.
        }
      }

      return await _finalizeAuthenticatedUser(
        user: user,
        fallbackEmail: normalizedEmail,
        role: role,
        schoolCode: normalizedSchoolCode,
        displayName: cleanDisplayName.isEmpty ? null : cleanDisplayName,
      );
    } on FirebaseAuthException catch (error) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: error.code,
        errorMessagePl: _mapFirebaseAuthError(error),
      );
    } on TimeoutException {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'timeout',
        errorMessagePl: 'Przekroczono czas rejestracji konta Firebase Auth.',
      );
    } catch (error) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'registration_error',
        errorMessagePl: 'Błąd rejestracji konta: $error',
      );
    }
  }

  /// Jawnie konwertuje anonimowe konto B2C na stałe konto e-mail/hasło przez `linkWithCredential`,
  /// zachowując dotychczasowy `uid`, postępy i uprawnienia `users/{uid}/entitlements/pro`.
  Future<OskAuthResult> linkAnonymousAccountWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final FirebaseAuth? auth = _resolveAuth();
    if (auth == null) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'firebase_auth_unavailable',
        errorMessagePl:
            'Powiązanie konta wymaga aktywnego połączenia z Firebase Auth.',
      );
    }

    final User? currentUser = auth.currentUser;
    if (currentUser != null && !currentUser.isAnonymous) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'already_linked',
        errorMessagePl: 'Bieżące konto jest już powiązane z adresem e-mail.',
      );
    }

    return registerWithEmailAndPassword(
      email: email,
      password: password,
      displayName: displayName,
      linkIfAnonymous: true,
    );
  }

  /// Logowanie e-mail/hasło lub e-mail/PIN (w trybie Firebase używa `signInWithEmailAndPassword`,
  /// w trybie testowym offline gdy `FirebaseBootstrap.isAvailable == false` obsługuje lokalną sesję).
  Future<OskAuthResult> signInWithEmailAndPin({
    required String email,
    required String pinOrPassword,
    OskUserRole role = OskUserRole.student,
    String? schoolCode,
    String? displayName,
  }) async {
    if (_resolveAuth() != null) {
      return signInWithEmailAndPassword(
        email: email,
        password: pinOrPassword.trim(),
        role: role,
        schoolCode: schoolCode,
        displayName: displayName,
      );
    }

    // Bezpieczny tryb offline wyłącznie dla testów jednostkowych (Firebase niedostępny).
    final String normalizedEmail = email.trim().toLowerCase();
    if (!emailRegex.hasMatch(normalizedEmail)) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'invalid_email',
        errorMessagePl: 'Podaj poprawny adres e-mail.',
      );
    }

    final String trimmedSecret = pinOrPassword.trim();
    if (trimmedSecret.length < 4) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'weak_pin_or_password',
        errorMessagePl: 'Hasło musi mieć co najmniej 4 znaki.',
      );
    }

    String? normalizedSchoolCode;
    if (schoolCode != null && schoolCode.trim().isNotEmpty) {
      normalizedSchoolCode = normalizeSchoolCode(schoolCode);
      if (!schoolCodeRegex.hasMatch(normalizedSchoolCode)) {
        return OskAuthResult.failure(
          currentSession: currentSession,
          errorCode: 'invalid_school_code',
          errorMessagePl:
              'Nieprawidłowy format kodu szkoły jazdy (OSK-XXXX-XXXX).',
        );
      }
    }

    final DateTime now = DateTime.now();
    final OskUserRole resolvedRole =
        role == OskUserRole.guest ? OskUserRole.student : role;
    final String userId = 'usr_${_shortHash(normalizedEmail)}';
    final String fallbackName = normalizedEmail.split('@').first;

    final OskAuthSession next = OskAuthSession(
      mode: OskAuthMode.b2b2cAuthenticated,
      role: resolvedRole,
      method: OskAuthMethod.emailAndPin,
      userId: userId,
      displayName: (displayName ?? '').trim().isNotEmpty
          ? displayName!.trim()
          : fallbackName,
      email: normalizedEmail,
      schoolCode: normalizedSchoolCode,
      schoolName: normalizedSchoolCode != null
          ? 'Ośrodek Szkolenia Kierowców ($normalizedSchoolCode)'
          : null,
      deviceId: _deviceId,
      authenticatedAt: now,
      expiresAt: now.add(const Duration(days: 90)),
    );

    await _commitSession(next);
    return OskAuthResult.ok(next);
  }

  /// Odczytuje przypisane szkoły użytkownika z `collectionGroup('members').where('uid', isEqualTo: uid)`.
  Future<List<OskCloudSchoolMembership>> fetchSchoolMembershipsForCurrentUser() async {
    final String? uid = _resolveAuth()?.currentUser?.uid ??
        (currentSession.isAuthenticatedB2b2c ? currentSession.userId : null);
    if (uid == null || uid.trim().isEmpty) {
      return const <OskCloudSchoolMembership>[];
    }

    final List<({String schoolId, Map<String, dynamic> data})> rawDocs;
    if (_queryMemberDocsOverride != null) {
      rawDocs = await _queryMemberDocsOverride(uid.trim());
    } else {
      final FirebaseFirestore? firestore = _resolveFirestore();
      if (firestore == null) {
        return const <OskCloudSchoolMembership>[];
      }
      final QuerySnapshot<Map<String, dynamic>> snapshot = await firestore
          .collectionGroup('members')
          .where('uid', isEqualTo: uid.trim())
          .get()
          .timeout(_authRequestTimeout);
      rawDocs = <({String schoolId, Map<String, dynamic> data})>[
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in snapshot.docs)
          if (doc.reference.parent.parent?.id.trim().isNotEmpty == true)
            (
              schoolId: doc.reference.parent.parent!.id.trim(),
              data: doc.data(),
            ),
      ];
    }

    final List<OskCloudSchoolMembership> memberships =
        <OskCloudSchoolMembership>[];
    for (final ({String schoolId, Map<String, dynamic> data}) entry
        in rawDocs) {
      final bool active = (entry.data['active'] as bool?) ?? false;
      if (!active) {
        continue;
      }
      memberships.add(
        OskCloudSchoolMembership(
          schoolId: entry.schoolId,
          role: (entry.data['role'] as String?)?.trim() ?? 'student',
          assignedInstructorId:
              (entry.data['assignedInstructorId'] as String?)?.trim(),
          displayName: (entry.data['displayName'] as String?)?.trim(),
          email: (entry.data['email'] as String?)?.trim(),
          active: active,
        ),
      );
    }
    return List<OskCloudSchoolMembership>.unmodifiable(memberships);
  }

  Future<OskAuthResult> _finalizeAuthenticatedUser({
    required User user,
    required String fallbackEmail,
    required OskUserRole role,
    String? schoolCode,
    String? displayName,
  }) async {
    final DateTime now = DateTime.now();
    final String? idToken = await _safeGetIdToken(user);
    final OskUserRole resolvedRole =
        role == OskUserRole.guest ? OskUserRole.student : role;
    final String resolvedEmail =
        (user.email ?? fallbackEmail).trim().toLowerCase();
    final String fallbackName =
        resolvedEmail.isNotEmpty ? resolvedEmail.split('@').first : 'Użytkownik';
    final String resolvedName = (displayName ?? '').trim().isNotEmpty
        ? displayName!.trim()
        : ((user.displayName ?? '').trim().isNotEmpty
            ? user.displayName!.trim()
            : fallbackName);

    final OskAuthSession next = OskAuthSession(
      mode: OskAuthMode.b2b2cAuthenticated,
      role: resolvedRole,
      method: OskAuthMethod.emailAndPassword,
      userId: user.uid,
      displayName: resolvedName,
      email: resolvedEmail,
      schoolCode: schoolCode,
      schoolName: schoolCode != null
          ? 'Ośrodek Szkolenia Kierowców ($schoolCode)'
          : null,
      accessToken: idToken,
      deviceId: _deviceId,
      authenticatedAt: now,
      expiresAt: now.add(const Duration(days: 90)),
    );

    await _commitSession(next);
    return OskAuthResult.ok(next);
  }

  /// Generuje 6-cyfrowy jednorazowy kod parowania urządzeń dla aktualnej sesji B2B2C.
  Future<OskDevicePairingTicket?> generateDevicePairingCode({
    Duration validFor = const Duration(minutes: 15),
  }) async {
    if (!currentSession.isAuthenticatedB2b2c) {
      return null;
    }
    final math.Random random = math.Random.secure();
    final String code =
        (100000 + random.nextInt(900000)).toString(); // zawsze 6 cyfr
    final OskDevicePairingTicket ticket = OskDevicePairingTicket(
      code: code,
      sessionSnapshot: currentSession,
      expiresAt: DateTime.now().add(validFor),
    );
    _pairingTickets[code] = ticket;
    await _persistPairingTickets();
    return ticket;
  }

  /// Rejestruje bilet parowania pochodzący z drugiego urządzenia (np. w testach lub sieci lokalnej).
  Future<void> registerExternalPairingTicket(
    OskDevicePairingTicket ticket,
  ) async {
    _pairingTickets[ticket.code] = ticket;
    await _persistPairingTickets();
  }

  /// Loguje / paruje urządzenie za pomocą 6-cyfrowego kodu parowania.
  Future<OskAuthResult> signInWithDevicePairingCode(String rawCode) async {
    final String normalizedCode = rawCode.trim().replaceAll(RegExp(r'\s+'), '');
    if (!pairingCodeRegex.hasMatch(normalizedCode)) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'invalid_pairing_code',
        errorMessagePl: 'Kod parowania musi składać się dokładnie z 6 cyfr.',
      );
    }

    final OskDevicePairingTicket? ticket = _pairingTickets[normalizedCode];
    if (ticket == null) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'pairing_code_not_found',
        errorMessagePl:
            'Nie znaleziono aktywnego kodu parowania. Wygeneruj nowy kod na pierwszym urządzeniu.',
      );
    }

    if (ticket.isExpired) {
      _pairingTickets.remove(normalizedCode);
      await _persistPairingTickets();
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'pairing_code_expired',
        errorMessagePl: 'Kod parowania wygasł. Wygeneruj nowy kod.',
      );
    }

    final DateTime now = DateTime.now();
    final OskAuthSession pairedSession = ticket.sessionSnapshot.copyWith(
      mode: OskAuthMode.b2b2cAuthenticated,
      method: OskAuthMethod.devicePairingCode,
      deviceId: _deviceId,
      authenticatedAt: now,
    );

    _pairingTickets.remove(normalizedCode);
    await _persistPairingTickets();
    await _commitSession(pairedSession);
    return OskAuthResult.ok(pairedSession);
  }

  /// Wylogowuje z konta B2B2C i bezpiecznie przywraca anonimowy tryb B2C bez utraty danych lokalnych.
  Future<void> signOut() async {
    final FirebaseAuth? auth = _resolveAuth();
    if (auth != null) {
      try {
        await auth.signOut();
      } catch (error) {
        AppLogger.instance.info(
          'OskCloudAuthService',
          'Błąd podczas signOut FirebaseAuth: $error',
        );
      }
      try {
        final UserCredential anon =
            await auth.signInAnonymously().timeout(const Duration(seconds: 6));
        if (anon.user != null) {
          await _commitSession(
            OskAuthSession.b2cAnonymous(
              userId: anon.user!.uid,
              deviceId: _deviceId,
            ),
          );
          return;
        }
      } catch (_) {
        // Offline po wylogowaniu — przechodzimy do lokalnej sesji B2C.
      }
    }

    await _commitSession(OskAuthSession.b2cAnonymous(deviceId: _deviceId));
  }

  /// Anuluje subskrypcje w testach jednostkowych.
  @visibleForTesting
  Future<void> disposeForTesting() async {
    await _authStateSubscription?.cancel();
    _authStateSubscription = null;
  }

  Future<void> _commitSession(OskAuthSession session) async {
    sessionNotifier.value = session;
    final String encoded = jsonEncode(session.toJson());
    _lastRawSessionJson = encoded;

    final SharedPreferences prefs =
        _loadedPrefs ?? await SharedPreferences.getInstance();
    _loadedPrefs = prefs;
    _isInitialized = true;
    await prefs.setString(sessionStorageKey, encoded);
  }

  void _loadPairingTicketsFromPrefs(SharedPreferences prefs) {
    _pairingTickets.clear();
    final String? raw = prefs.getString(pairingTicketsStorageKey);
    if (raw == null || raw.trim().isEmpty) {
      return;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        decoded.forEach((String key, dynamic value) {
          if (value is Map<String, dynamic>) {
            final OskDevicePairingTicket ticket =
                OskDevicePairingTicket.fromJson(value);
            if (!ticket.isExpired) {
              _pairingTickets[key] = ticket;
            }
          }
        });
      }
    } catch (_) {
      // Ignorujemy uszkodzony cache biletów parowania.
    }
  }

  Future<void> _persistPairingTickets() async {
    final SharedPreferences prefs =
        _loadedPrefs ?? await SharedPreferences.getInstance();
    _loadedPrefs = prefs;
    final Map<String, dynamic> encodedMap = <String, dynamic>{
      for (final MapEntry<String, OskDevicePairingTicket> entry
          in _pairingTickets.entries)
        if (!entry.value.isExpired) entry.key: entry.value.toJson(),
    };
    await prefs.setString(pairingTicketsStorageKey, jsonEncode(encodedMap));
  }

  static Future<String?> _safeGetIdToken(User user) async {
    try {
      return await user.getIdToken();
    } catch (_) {
      return null;
    }
  }

  static String _mapFirebaseAuthError(FirebaseAuthException error) {
    return switch (error.code) {
      'invalid-email' => 'Podaj poprawny adres e-mail.',
      'user-disabled' => 'To konto zostało zablokowane przez administratora.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' =>
        'Nieprawidłowy adres e-mail lub hasło.',
      'email-already-in-use' ||
      'credential-already-in-use' =>
        'Ten adres e-mail jest już przypisany do innego konta. Zaloguj się.',
      'weak-password' =>
        'Hasło jest zbyt słabe (wymagane co najmniej 6 znaków).',
      'too-many-requests' =>
        'Zbyt wiele nieudanych prób logowania. Odczekaj chwilę i spróbuj ponownie.',
      'network-request-failed' =>
        'Brak połączenia z internetem. Sprawdź sieć i spróbuj ponownie.',
      'operation-not-allowed' =>
        'Logowanie e-mail/hasło nie jest włączone w konfiguracji Firebase.',
      _ =>
        'Błąd uwierzytelniania (${error.code}): ${error.message ?? 'spróbuj ponownie'}.',
    };
  }

  static String _shortHash(String input) {
    final Digest digest = sha256.convert(utf8.encode(input));
    return digest.toString().substring(0, 12);
  }

  static String _generateDeviceId() {
    final int rand = math.Random.secure().nextInt(0x7fffffff);
    final int ts = DateTime.now().millisecondsSinceEpoch;
    return 'dev_${_shortHash('$ts:$rand')}';
  }
}

/// Provider singletonu [OskCloudAuthService].
final oskCloudAuthServiceProvider = Provider<OskCloudAuthService>(
  (Ref ref) {
    final OskCloudAuthService service = OskCloudAuthService.instance;
    final SharedPreferences? prefs = ref.watch(sharedPreferencesProvider);
    if (prefs != null) {
      service.syncFromPrefs(prefs);
    }
    return service;
  },
);

/// Reaktywny provider aktualnej sesji użytkownika (B2C / B2B2C).
final oskAuthSessionProvider =
    NotifierProvider<OskAuthSessionNotifier, OskAuthSession>(
  OskAuthSessionNotifier.new,
);

class OskAuthSessionNotifier extends Notifier<OskAuthSession> {
  OskCloudAuthService? _attachedService;

  @override
  OskAuthSession build() {
    final OskCloudAuthService service = ref.watch(oskCloudAuthServiceProvider);
    if (!identical(_attachedService, service)) {
      _attachedService?.sessionNotifier.removeListener(_onSessionChanged);
      _attachedService = service;
      service.sessionNotifier.addListener(_onSessionChanged);
      ref.onDispose(() {
        service.sessionNotifier.removeListener(_onSessionChanged);
      });
    }
    return service.currentSession;
  }

  void _onSessionChanged() {
    final OskCloudAuthService? service = _attachedService;
    if (service != null) {
      state = service.currentSession;
    }
  }
}
