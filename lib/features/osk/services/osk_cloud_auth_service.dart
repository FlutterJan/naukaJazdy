import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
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
      'instructor' => OskUserRole.instructor,
      _ => OskUserRole.guest,
    };
  }
}

/// Metoda uwierzytelnienia użyta do nawiązania sesji B2B2C.
enum OskAuthMethod {
  none,
  schoolCode,
  emailAndPin,
  devicePairingCode;

  static OskAuthMethod fromString(String? value) {
    return switch (value) {
      'schoolCode' => OskAuthMethod.schoolCode,
      'emailAndPin' => OskAuthMethod.emailAndPin,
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

  /// Domyślna sesja B2C bez rejestracji i logowania.
  factory OskAuthSession.b2cAnonymous({String deviceId = 'local_device'}) {
    return OskAuthSession(
      mode: OskAuthMode.b2cAnonymous,
      role: OskUserRole.guest,
      method: OskAuthMethod.none,
      userId: 'b2c_local_user',
      displayName: 'Kursant (Tryb lokalny)',
      deviceId: deviceId,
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
    return OskAuthSession(
      mode: OskAuthMode.fromString(json['mode'] as String?),
      role: OskUserRole.fromString(json['role'] as String?),
      method: OskAuthMethod.fromString(json['method'] as String?),
      userId: (json['userId'] as String?) ?? 'b2c_local_user',
      displayName: (json['displayName'] as String?) ?? 'Kursant',
      email: json['email'] as String?,
      schoolCode: json['schoolCode'] as String?,
      schoolName: json['schoolName'] as String?,
      pkkNumber: json['pkkNumber'] as String?,
      accessToken: json['accessToken'] as String?,
      refreshToken: json['refreshToken'] as String?,
      deviceId: (json['deviceId'] as String?) ?? 'local_device',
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

/// Wynik operacji logowania lub parowania urządzeń.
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

/// Serwis zarządzający kontami kursantów i instruktorów OSK oraz sesją B2C/B2B2C.
///
/// W trybie domyślnym (`b2cAnonymous`) aplikacja działa w 100% bez rejestracji.
/// Po zalogowaniu kodem OSK (`OSK-XXXX-XXXX`), adresem e-mail + PIN/hasłem lub
/// 6-cyfrowym kodem parowania urządzeń, sesja przechodzi w tryb `b2b2cAuthenticated`.
class OskCloudAuthService {
  static const String sessionStorageKey = 'osk_cloud_auth_session_v1';
  static const String deviceIdStorageKey = 'osk_cloud_device_id_v1';
  static const String pairingTicketsStorageKey = 'osk_cloud_pairing_tickets_v1';

  static final RegExp schoolCodeRegex = RegExp(r'^OSK-[A-Z0-9]{4}-[A-Z0-9]{4}$');
  static final RegExp emailRegex =
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$', caseSensitive: false);
  static final RegExp pairingCodeRegex = RegExp(r'^\d{6}$');

  static final OskCloudAuthService instance = OskCloudAuthService._internal();

  factory OskCloudAuthService() => instance;

  OskCloudAuthService._internal()
      : sessionNotifier = ValueNotifier<OskAuthSession>(
          OskAuthSession.b2cAnonymous(),
        );

  /// Izolowana instancja do testów jednostkowych i widżetowych.
  @visibleForTesting
  OskCloudAuthService.detached()
      : sessionNotifier = ValueNotifier<OskAuthSession>(
          OskAuthSession.b2cAnonymous(),
        );

  final ValueNotifier<OskAuthSession> sessionNotifier;
  final Map<String, OskDevicePairingTicket> _pairingTickets =
      <String, OskDevicePairingTicket>{};

  SharedPreferences? _loadedPrefs;
  String? _lastRawSessionJson;
  bool _isInitialized = false;
  String _deviceId = 'local_device';

  bool get isInitialized => _isInitialized;
  OskAuthSession get currentSession => sessionNotifier.value;
  String get deviceId => _deviceId;

  Future<void> ensureInitialized({SharedPreferences? prefs}) async {
    final SharedPreferences resolvedPrefs =
        prefs ?? await SharedPreferences.getInstance();
    syncFromPrefs(resolvedPrefs);
  }

  void syncFromPrefs(SharedPreferences prefs) {
    final String? storedDeviceId = prefs.getString(deviceIdStorageKey);
    if (storedDeviceId != null && storedDeviceId.trim().isNotEmpty) {
      _deviceId = storedDeviceId.trim();
    } else {
      _deviceId = _generateDeviceId();
      prefs.setString(deviceIdStorageKey, _deviceId);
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
      sessionNotifier.value = OskAuthSession.b2cAnonymous(deviceId: _deviceId);
      _isInitialized = true;
      return;
    }

    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final OskAuthSession parsed = OskAuthSession.fromJson(decoded);
        sessionNotifier.value = parsed.isExpired
            ? OskAuthSession.b2cAnonymous(deviceId: _deviceId)
            : parsed;
      } else {
        sessionNotifier.value =
            OskAuthSession.b2cAnonymous(deviceId: _deviceId);
      }
    } catch (_) {
      sessionNotifier.value = OskAuthSession.b2cAnonymous(deviceId: _deviceId);
    }

    _isInitialized = true;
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
    final String userId = 'osk_${_shortHash(normalizedCode)}';
    final String token = _buildToken(userId, now);

    final OskAuthSession next = OskAuthSession(
      mode: OskAuthMode.b2b2cAuthenticated,
      role: OskUserRole.student,
      method: OskAuthMethod.schoolCode,
      userId: userId,
      displayName: resolvedName,
      schoolCode: normalizedCode,
      schoolName: (schoolName ?? '').trim().isNotEmpty
          ? schoolName!.trim()
          : 'Ośrodek Szkolenia Kierowców ($normalizedCode)',
      pkkNumber: (pkkNumber ?? '').trim().isNotEmpty ? pkkNumber!.trim() : null,
      accessToken: token,
      refreshToken: 'ref_$token',
      deviceId: _deviceId,
      authenticatedAt: now,
      expiresAt: now.add(const Duration(days: 90)),
    );

    await _commitSession(next);
    return OskAuthResult.ok(next);
  }

  /// Logowanie adresem e-mail i kodem PIN lub hasłem (kursant lub instruktor).
  Future<OskAuthResult> signInWithEmailAndPin({
    required String email,
    required String pinOrPassword,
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

    final String trimmedSecret = pinOrPassword.trim();
    if (trimmedSecret.length < 4) {
      return OskAuthResult.failure(
        currentSession: currentSession,
        errorCode: 'weak_pin_or_password',
        errorMessagePl: 'PIN lub hasło musi mieć co najmniej 4 znaki.',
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
    final String token = _buildToken(userId, now);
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
      accessToken: token,
      refreshToken: 'ref_$token',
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
      accessToken: _buildToken(ticket.sessionSnapshot.userId, now),
    );

    _pairingTickets.remove(normalizedCode);
    await _persistPairingTickets();
    await _commitSession(pairedSession);
    return OskAuthResult.ok(pairedSession);
  }

  /// Wylogowuje z konta B2B2C i bezpiecznie przywraca domyślny tryb B2C bez utraty danych lokalnych.
  Future<void> signOut() async {
    await _commitSession(OskAuthSession.b2cAnonymous(deviceId: _deviceId));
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

  static String _shortHash(String input) {
    final Digest digest = sha256.convert(utf8.encode(input));
    return digest.toString().substring(0, 12);
  }

  static String _buildToken(String userId, DateTime issuedAt) {
    final String payload = '$userId:${issuedAt.millisecondsSinceEpoch}';
    return sha256.convert(utf8.encode(payload)).toString();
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
final oskAuthSessionProvider = NotifierProvider<OskAuthSessionNotifier, OskAuthSession>(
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
