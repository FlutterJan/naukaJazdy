import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Niezmienny model danych podmiotu prowadzącego platformę z dokumentu
/// Cloud Firestore `platform_config/legal_entity` (z cache offline).
@immutable
class PlatformLegalEntityConfig {
  final String publisherName;
  final String legalForm;
  final String nip;
  final String address;
  final String iban;
  final String blikPhone;
  final String supportEmail;
  final String rodoEmail;
  final String vatExemptionNote;
  final DateTime? updatedAt;

  const PlatformLegalEntityConfig({
    this.publisherName = '',
    this.legalForm = '',
    this.nip = '',
    this.address = '',
    this.iban = '',
    this.blikPhone = '',
    this.supportEmail = '',
    this.rodoEmail = '',
    this.vatExemptionNote = '',
    this.updatedAt,
  });

  const PlatformLegalEntityConfig.empty()
      : publisherName = '',
        legalForm = '',
        nip = '',
        address = '',
        iban = '',
        blikPhone = '',
        supportEmail = '',
        rodoEmail = '',
        vatExemptionNote = '',
        updatedAt = null;

  bool get isConfigured => publisherName.trim().isNotEmpty;
  bool get hasIban => iban.trim().isNotEmpty;
  bool get hasBlikPhone => blikPhone.trim().isNotEmpty;

  String get effectiveRodoEmail {
    final String rodo = rodoEmail.trim();
    if (rodo.isNotEmpty) return rodo;
    return supportEmail.trim();
  }

  String get displaySellerName => publisherName.trim().isNotEmpty
      ? publisherName.trim()
      : 'Wydawca Platformy Nauka Jazdy (konfiguracja platform_config/legal_entity)';

  String get displaySellerNip => nip.trim().isNotEmpty
      ? nip.trim()
      : 'Do uzupełnienia w platform_config/legal_entity';

  String get displaySellerAddress => address.trim().isNotEmpty
      ? address.trim()
      : 'Adres korespondencyjny do uzupełnienia w platform_config/legal_entity';

  factory PlatformLegalEntityConfig.fromMap(Map<String, dynamic> map) {
    return PlatformLegalEntityConfig(
      publisherName: _readString(map['publisherName']),
      legalForm: _readString(map['legalForm']),
      nip: _readString(map['nip']),
      address: _readString(map['address']),
      iban: _readString(map['iban']),
      blikPhone: _readString(map['blikPhone']),
      supportEmail: _readString(map['supportEmail']),
      rodoEmail: _readString(map['rodoEmail']),
      vatExemptionNote: _readString(map['vatExemptionNote']),
      updatedAt: _parseTimestamp(map['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'publisherName': publisherName,
        'legalForm': legalForm,
        'nip': nip,
        'address': address,
        'iban': iban,
        'blikPhone': blikPhone,
        'supportEmail': supportEmail,
        'rodoEmail': rodoEmail,
        'vatExemptionNote': vatExemptionNote,
        if (updatedAt != null) 'updatedAtMs': updatedAt!.millisecondsSinceEpoch,
      };

  static String _readString(Object? value) {
    if (value is String) return value.trim();
    return '';
  }

  static DateTime? _parseTimestamp(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    }
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(value.trim());
    }
    return null;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PlatformLegalEntityConfig &&
        other.publisherName == publisherName &&
        other.legalForm == legalForm &&
        other.nip == nip &&
        other.address == address &&
        other.iban == iban &&
        other.blikPhone == blikPhone &&
        other.supportEmail == supportEmail &&
        other.rodoEmail == rodoEmail &&
        other.vatExemptionNote == vatExemptionNote &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        publisherName,
        legalForm,
        nip,
        address,
        iban,
        blikPhone,
        supportEmail,
        rodoEmail,
        vatExemptionNote,
        updatedAt,
      );
}

/// Serwis pobierający i buforujący offline dane prawne oraz rozliczeniowe
/// platformy z dokumentu Firestore `platform_config/legal_entity`.
class PlatformLegalConfigService extends ChangeNotifier {
  static const String prefsCacheKey = 'platform_config_legal_entity_v1';
  static const String collectionPath = 'platform_config';
  static const String documentId = 'legal_entity';

  static final PlatformLegalConfigService instance =
      PlatformLegalConfigService._();

  PlatformLegalConfigService._();

  SharedPreferences? _prefs;
  PlatformLegalEntityConfig _current = const PlatformLegalEntityConfig.empty();
  bool _hasLoadedCache = false;
  bool _hasFetchedRemote = false;
  bool _isLoading = false;
  Future<PlatformLegalEntityConfig>? _inFlightLoad;

  PlatformLegalEntityConfig get current => _current;
  bool get isLoaded => _hasLoadedCache || _hasFetchedRemote;
  bool get isLoading => _isLoading;

  /// Wczytuje buforowane dane z [prefs] bez operacji sieciowych.
  void loadFromPrefs(SharedPreferences prefs) {
    _prefs = prefs;
    final String? raw = prefs.getString(prefsCacheKey);
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final PlatformLegalEntityConfig parsed =
              PlatformLegalEntityConfig.fromMap(decoded);
          _hasLoadedCache = true;
          if (_current != parsed) {
            _current = parsed;
            notifyListeners();
          }
          return;
        }
      } catch (_) {
        // Ignorujemy uszkodzony cache i czekamy na odczyt z Firestore.
      }
    }
    _hasLoadedCache = true;
  }

  /// Ładuje konfigurację z cache offline oraz (jeśli dostępne) z Firestore
  /// `platform_config/legal_entity`.
  Future<PlatformLegalEntityConfig> load({
    SharedPreferences? prefs,
    bool forceRefresh = false,
    FirebaseFirestore? firestoreOverride,
    Future<Map<String, dynamic>?> Function()? fetchOverride,
  }) async {
    if (prefs != null) {
      loadFromPrefs(prefs);
    } else if (!_hasLoadedCache) {
      final SharedPreferences? resolved = await _resolvePrefs();
      if (resolved != null) {
        loadFromPrefs(resolved);
      }
    }

    if (!forceRefresh && _hasFetchedRemote && fetchOverride == null) {
      return _current;
    }

    final Future<PlatformLegalEntityConfig>? existing = _inFlightLoad;
    if (existing != null && !forceRefresh) {
      return existing;
    }

    final Future<PlatformLegalEntityConfig> future = _performRemoteFetch(
      firestoreOverride: firestoreOverride,
      fetchOverride: fetchOverride,
    );
    _inFlightLoad = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightLoad, future)) {
        _inFlightLoad = null;
      }
    }
  }

  Future<PlatformLegalEntityConfig> _performRemoteFetch({
    FirebaseFirestore? firestoreOverride,
    Future<Map<String, dynamic>?> Function()? fetchOverride,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      Map<String, dynamic>? rawMap;
      if (fetchOverride != null) {
        rawMap = await fetchOverride();
      } else if (FirebaseBootstrap.isAvailable) {
        final FirebaseFirestore? db =
            firestoreOverride ?? FirebaseBootstrap.firestoreOrNull;
        if (db != null) {
          final DocumentSnapshot<Map<String, dynamic>> snapshot =
              await db.collection(collectionPath).doc(documentId).get();
          if (snapshot.exists) {
            rawMap = snapshot.data();
          }
        }
      }

      if (rawMap != null) {
        final PlatformLegalEntityConfig next =
            PlatformLegalEntityConfig.fromMap(rawMap);
        _current = next;
        _hasFetchedRemote = true;
        final SharedPreferences? prefs = await _resolvePrefs();
        if (prefs != null) {
          await prefs.setString(prefsCacheKey, jsonEncode(next.toJson()));
        }
      } else if (FirebaseBootstrap.isAvailable || fetchOverride != null) {
        _hasFetchedRemote = true;
      }
    } catch (error, stackTrace) {
      AppLogger.instance.error(
        'PlatformLegalConfigService',
        error,
        stackTrace: stackTrace,
        message: 'Nie udało się pobrać platform_config/legal_entity',
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return _current;
  }

  Future<SharedPreferences?> _resolvePrefs() async {
    if (_prefs != null) return _prefs;
    try {
      _prefs = await SharedPreferences.getInstance();
      return _prefs;
    } catch (_) {
      return null;
    }
  }

  /// Ustawia konfigurację w testach jednostkowych i widżetowych.
  @visibleForTesting
  void setConfigForTesting(PlatformLegalEntityConfig config) {
    _current = config;
    _hasLoadedCache = true;
    _hasFetchedRemote = true;
    notifyListeners();
  }

  /// Resetuje stan singletona pomiędzy testami.
  @visibleForTesting
  void resetForTesting() {
    _prefs = null;
    _current = const PlatformLegalEntityConfig.empty();
    _hasLoadedCache = false;
    _hasFetchedRemote = false;
    _isLoading = false;
    _inFlightLoad = null;
    notifyListeners();
  }
}

/// Provider Riverpod udostępniający dane podmiotu z `platform_config/legal_entity`.
final platformLegalConfigProvider =
    NotifierProvider<PlatformLegalConfigNotifier, PlatformLegalEntityConfig>(
  PlatformLegalConfigNotifier.new,
);

/// Notifier synchronizujący [PlatformLegalConfigService] ze stanem Riverpod.
class PlatformLegalConfigNotifier extends Notifier<PlatformLegalEntityConfig> {
  PlatformLegalConfigService get _service =>
      PlatformLegalConfigService.instance;

  void _onServiceChanged() {
    if (!ref.mounted) return;
    if (state != _service.current) {
      state = _service.current;
    }
  }

  @override
  PlatformLegalEntityConfig build() {
    final SharedPreferences? prefs = ref.watch(sharedPreferencesProvider);
    if (prefs != null) {
      _service.loadFromPrefs(prefs);
    }
    _service.addListener(_onServiceChanged);
    ref.onDispose(() {
      _service.removeListener(_onServiceChanged);
    });
    unawaited(_service.load(prefs: prefs));
    return _service.current;
  }

  Future<PlatformLegalEntityConfig> refresh() =>
      _service.load(forceRefresh: true);
}
