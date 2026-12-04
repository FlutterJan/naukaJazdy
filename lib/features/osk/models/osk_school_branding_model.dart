import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pełny model identyfikacji wizualnej (Co-Branding / White-Label)
/// partnerskiego Ośrodka Szkolenia Kierowców (OSK).
@immutable
class OskSchoolBrandingModel {
  final String schoolId;
  final String schoolCode;
  final String schoolName;
  final String city;

  /// Numer w rejestrze przedsiębiorców prowadzących OSK (np. `00421464P`).
  final String oskRegistryNumber;
  final String phoneNumber;
  final String email;
  final String websiteUrl;
  final String address;
  final String leadInstructorName;
  final int accentColorHex;
  final String logoInitials;
  final String? logoUrl;

  /// Link do wizytówki Google Maps (Google Moja Firma) do zbierania opinii 5★.
  final String googleMapsReviewUrl;

  /// Tekst bonusu za polecenie znajomego do szkoły jazdy.
  final String referralBonusText;

  static const String defaultReferralBonusText =
      'Poleć nasz OSK znajomemu – otrzymasz 1 godzinę jazdy doszkalającej przed WORD gratis!';

  const OskSchoolBrandingModel({
    required this.schoolId,
    this.schoolCode = '',
    required this.schoolName,
    this.city = '',
    this.oskRegistryNumber = '',
    this.phoneNumber = '',
    this.email = '',
    this.websiteUrl = '',
    this.address = '',
    this.leadInstructorName = '',
    this.accentColorHex = 0xFF2563EB,
    this.logoInitials = '',
    this.logoUrl,
    this.googleMapsReviewUrl = '',
    this.referralBonusText = '',
  });

  /// Tekst bonusu za polecenie (ustawiony przez szkołę lub domyślny).
  String get effectiveReferralBonusText => referralBonusText.trim().isNotEmpty
      ? referralBonusText.trim()
      : defaultReferralBonusText;

  /// Kolor przewodni szkoły jako obiekt `Color`.
  Color get accentColor => Color(accentColorHex);

  /// Inicjały herbu OSK: jawnie ustawione lub wyliczone automatycznie z nazwy.
  String get effectiveInitials {
    final String trimmed = logoInitials.trim().toUpperCase();
    if (trimmed.isNotEmpty) {
      return trimmed.length > 3 ? trimmed.substring(0, 3) : trimmed;
    }
    final List<String> words = schoolName
        .trim()
        .split(RegExp(r'[\s\-]+'))
        .where((String w) => w.isNotEmpty && w.toUpperCase() != 'OSK')
        .toList();
    if (words.isEmpty) {
      final String idClean = schoolId.trim().toUpperCase();
      return idClean.length >= 2 ? idClean.substring(0, 2) : 'OSK';
    }
    if (words.length == 1) {
      final String w = words.first.toUpperCase();
      return w.length >= 2 ? w.substring(0, 2) : w;
    }
    return '${words[0][0]}${words[1][0]}'.toUpperCase();
  }

  bool get hasContactDetails =>
      phoneNumber.trim().isNotEmpty ||
      email.trim().isNotEmpty ||
      websiteUrl.trim().isNotEmpty ||
      address.trim().isNotEmpty ||
      leadInstructorName.trim().isNotEmpty;

  OskSchoolBrandingModel copyWith({
    String? schoolId,
    String? schoolCode,
    String? schoolName,
    String? city,
    String? oskRegistryNumber,
    String? phoneNumber,
    String? email,
    String? websiteUrl,
    String? address,
    String? leadInstructorName,
    int? accentColorHex,
    String? logoInitials,
    String? logoUrl,
    bool clearLogoUrl = false,
    String? googleMapsReviewUrl,
    String? referralBonusText,
  }) {
    return OskSchoolBrandingModel(
      schoolId: schoolId ?? this.schoolId,
      schoolCode: schoolCode ?? this.schoolCode,
      schoolName: schoolName ?? this.schoolName,
      city: city ?? this.city,
      oskRegistryNumber: oskRegistryNumber ?? this.oskRegistryNumber,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      websiteUrl: websiteUrl ?? this.websiteUrl,
      address: address ?? this.address,
      leadInstructorName: leadInstructorName ?? this.leadInstructorName,
      accentColorHex: accentColorHex ?? this.accentColorHex,
      logoInitials: logoInitials ?? this.logoInitials,
      logoUrl: clearLogoUrl ? null : (logoUrl ?? this.logoUrl),
      googleMapsReviewUrl: googleMapsReviewUrl ?? this.googleMapsReviewUrl,
      referralBonusText: referralBonusText ?? this.referralBonusText,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'schoolId': schoolId,
        if (schoolCode.trim().isNotEmpty) 'schoolCode': schoolCode,
        'schoolName': schoolName,
        'city': city,
        'oskRegistryNumber': oskRegistryNumber,
        'phoneNumber': phoneNumber,
        'email': email,
        'websiteUrl': websiteUrl,
        'address': address,
        'leadInstructorName': leadInstructorName,
        'accentColorHex': accentColorHex,
        'logoInitials': logoInitials,
        if (logoUrl != null && logoUrl!.trim().isNotEmpty) 'logoUrl': logoUrl,
        if (googleMapsReviewUrl.trim().isNotEmpty)
          'googleMapsReviewUrl': googleMapsReviewUrl,
        if (referralBonusText.trim().isNotEmpty)
          'referralBonusText': referralBonusText,
      };

  factory OskSchoolBrandingModel.fromJson(Map<String, Object?> json) {
    final String rawId = (json['schoolId'] as String?)?.trim() ?? 'OSK';
    final String rawCode = (json['schoolCode'] as String?)?.trim() ?? '';
    final String rawName =
        (json['schoolName'] as String?)?.trim() ?? 'Szkoła Jazdy OSK';
    final Object? colorRaw = json['accentColorHex'];
    final int colorHex = colorRaw is num ? colorRaw.toInt() : 0xFF2563EB;
    final String phone = ((json['phoneNumber'] as String?) ??
            (json['phone'] as String?) ??
            '')
        .trim();
    final String registry = ((json['oskRegistryNumber'] as String?) ??
            (json['registryNumber'] as String?) ??
            '')
        .trim();

    return OskSchoolBrandingModel(
      schoolId: rawId.isEmpty ? 'OSK' : rawId,
      schoolCode: rawCode,
      schoolName: rawName.isEmpty ? 'Szkoła Jazdy OSK' : rawName,
      city: (json['city'] as String?)?.trim() ?? '',
      oskRegistryNumber: registry,
      phoneNumber: phone,
      email: (json['email'] as String?)?.trim() ?? '',
      websiteUrl: (json['websiteUrl'] as String?)?.trim() ?? '',
      address: (json['address'] as String?)?.trim() ?? '',
      leadInstructorName: (json['leadInstructorName'] as String?)?.trim() ?? '',
      accentColorHex: colorHex,
      logoInitials: (json['logoInitials'] as String?)?.trim() ?? '',
      logoUrl: (json['logoUrl'] as String?)?.trim(),
      googleMapsReviewUrl:
          (json['googleMapsReviewUrl'] as String?)?.trim() ?? '',
      referralBonusText: (json['referralBonusText'] as String?)?.trim() ?? '',
    );
  }

  /// Koduje branding w zwięzłym tokenie `base64Url` (bez paddingu)
  /// do osadzenia w rozszerzonym kodzie vouchera OSK (`~<token>`).
  String encodeVoucherMetadataToken() {
    final Map<String, Object?> compact = <String, Object?>{
      'id': schoolId,
      'n': schoolName,
      'c': city,
      if (oskRegistryNumber.isNotEmpty) 'r': oskRegistryNumber,
      if (phoneNumber.isNotEmpty) 'p': phoneNumber,
      if (email.isNotEmpty) 'e': email,
      if (websiteUrl.isNotEmpty) 'w': websiteUrl,
      if (address.isNotEmpty) 'a': address,
      if (leadInstructorName.isNotEmpty) 'i': leadInstructorName,
      'h': accentColorHex,
      if (logoInitials.isNotEmpty) 'l': logoInitials,
      if (logoUrl != null && logoUrl!.trim().isNotEmpty) 'u': logoUrl,
      if (googleMapsReviewUrl.trim().isNotEmpty) 'g': googleMapsReviewUrl,
      if (referralBonusText.trim().isNotEmpty) 'b': referralBonusText,
    };
    final List<int> bytes = utf8.encode(jsonEncode(compact));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  /// Dekoduje token brandingu osadzony w kodzie vouchera OSK.
  static OskSchoolBrandingModel? tryDecodeVoucherMetadataToken(String token) {
    final String cleaned = token.trim();
    if (cleaned.isEmpty) return null;
    try {
      final String padded = cleaned.padRight(
        cleaned.length + ((4 - cleaned.length % 4) % 4),
        '=',
      );
      final String jsonStr = utf8.decode(base64Url.decode(padded));
      final Object? decoded = jsonDecode(jsonStr);
      if (decoded is! Map) return null;
      final Map<String, Object?> map = decoded.cast<String, Object?>();
      if (map.containsKey('schoolName')) {
        return OskSchoolBrandingModel.fromJson(map);
      }
      final Object? colorRaw = map['h'];
      return OskSchoolBrandingModel(
        schoolId: (map['id'] as String?)?.trim() ?? 'OSK',
        schoolName: (map['n'] as String?)?.trim() ?? 'Szkoła Jazdy OSK',
        city: (map['c'] as String?)?.trim() ?? 'Polska',
        oskRegistryNumber: (map['r'] as String?)?.trim() ?? '',
        phoneNumber: (map['p'] as String?)?.trim() ?? '',
        email: (map['e'] as String?)?.trim() ?? '',
        websiteUrl: (map['w'] as String?)?.trim() ?? '',
        address: (map['a'] as String?)?.trim() ?? '',
        leadInstructorName: (map['i'] as String?)?.trim() ?? '',
        accentColorHex: colorRaw is num ? colorRaw.toInt() : 0xFF2563EB,
        logoInitials: (map['l'] as String?)?.trim() ?? '',
        logoUrl: (map['u'] as String?)?.trim(),
        googleMapsReviewUrl: (map['g'] as String?)?.trim() ?? '',
        referralBonusText: (map['b'] as String?)?.trim() ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OskSchoolBrandingModel &&
        other.schoolId == schoolId &&
        other.schoolCode == schoolCode &&
        other.schoolName == schoolName &&
        other.city == city &&
        other.oskRegistryNumber == oskRegistryNumber &&
        other.phoneNumber == phoneNumber &&
        other.email == email &&
        other.websiteUrl == websiteUrl &&
        other.address == address &&
        other.leadInstructorName == leadInstructorName &&
        other.accentColorHex == accentColorHex &&
        other.logoInitials == logoInitials &&
        other.logoUrl == logoUrl &&
        other.googleMapsReviewUrl == googleMapsReviewUrl &&
        other.referralBonusText == referralBonusText;
  }

  @override
  int get hashCode => Object.hash(
        schoolId,
        schoolCode,
        schoolName,
        city,
        oskRegistryNumber,
        phoneNumber,
        email,
        websiteUrl,
        address,
        leadInstructorName,
        accentColorHex,
        logoInitials,
        logoUrl,
        googleMapsReviewUrl,
        referralBonusText,
      );
}

/// Trwały rejestr profili White-Label OSK synchronizowany z dokumentami
/// `schools/{schoolId}/public/branding` w Cloud Firestore oraz `SharedPreferences`.
class OskSchoolBrandingRegistry extends ChangeNotifier {
  static const String keyCustomBrandingsJson =
      'osk_custom_school_brandings_v1';

  static final OskSchoolBrandingRegistry instance =
      OskSchoolBrandingRegistry._internal();

  OskSchoolBrandingRegistry._internal();

  /// Konstruktor izolowanej instancji do testów jednostkowych i widżetowych.
  @visibleForTesting
  OskSchoolBrandingRegistry.detached();

  final Map<String, OskSchoolBrandingModel> _customBrandings =
      <String, OskSchoolBrandingModel>{};
  final Set<String> _fetchedRemoteSchoolIds = <String>{};
  final Set<String> _pendingRemoteFetches = <String>{};

  SharedPreferences? _prefs;
  bool _loaded = false;

  Map<String, OskSchoolBrandingModel> get customBrandings =>
      Map<String, OskSchoolBrandingModel>.unmodifiable(_customBrandings);

  /// Zwraca katalog skonfigurowanych i pobranych z Firestore szkół OSK.
  List<OskSchoolBrandingModel> get allProfiles =>
      _customBrandings.values.toList(growable: false);

  /// Resetuje pamięć podręczną rejestru na potrzeby testów jednostkowych.
  @visibleForTesting
  void resetForTesting() {
    _customBrandings.clear();
    _fetchedRemoteSchoolIds.clear();
    _pendingRemoteFetches.clear();
    _prefs = null;
    _loaded = false;
  }

  /// Wczytuje zapisane profile White-Label z `SharedPreferences`.
  void loadFromPrefs(SharedPreferences prefs) {
    if (_loaded && identical(_prefs, prefs)) return;
    _prefs = prefs;
    final String? raw = prefs.getString(keyCustomBrandingsJson);
    _customBrandings.clear();
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(raw);
        if (decoded is Map) {
          for (final MapEntry<Object?, Object?> entry in decoded.entries) {
            if (entry.key is String && entry.value is Map) {
              final OskSchoolBrandingModel model =
                  OskSchoolBrandingModel.fromJson(
                (entry.value as Map).cast<String, Object?>(),
              );
              _customBrandings[entry.key! as String] = model;
            }
          }
        }
      } catch (_) {
        // Ignorujemy uszkodzony zapis JSON.
      }
    }
    _loaded = true;
    notifyListeners();
  }

  /// Pobiera publiczny branding szkoły z `schools/{schoolId}/public/branding` w Firestore,
  /// zapisuje go w lokalnej pamięci podręcznej i powiadamia subskrybentów UI.
  Future<OskSchoolBrandingModel?> fetchBrandingFromFirestore(
    String schoolId, {
    FirebaseFirestore? firestore,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final String cleanId = schoolId.trim();
    if (cleanId.isEmpty) return null;

    final FirebaseFirestore? resolvedFirestore =
        firestore ?? FirebaseBootstrap.firestoreOrNull;
    if (resolvedFirestore == null) return null;

    try {
      final DocumentSnapshot<Map<String, dynamic>> snap =
          await resolvedFirestore
              .collection('schools')
              .doc(cleanId)
              .collection('public')
              .doc('branding')
              .get()
              .timeout(timeout);
      _fetchedRemoteSchoolIds.add(cleanId);
      if (!snap.exists) return null;
      final Map<String, dynamic>? raw = snap.data();
      if (raw == null || raw.isEmpty) return null;

      final Map<String, Object?> normalizedMap = <String, Object?>{
        for (final MapEntry<String, dynamic> e in raw.entries) e.key: e.value,
        if ((raw['schoolId'] as String?)?.trim().isNotEmpty != true)
          'schoolId': cleanId,
      };
      final OskSchoolBrandingModel model =
          OskSchoolBrandingModel.fromJson(normalizedMap);
      await saveCustomBranding(model);
      return model;
    } catch (error) {
      AppLogger.instance.info(
        'OskSchoolBrandingRegistry',
        'Nie udało się pobrać brandingu szkoły $cleanId z Firestore: $error',
      );
      return null;
    }
  }

  /// Jednorazowo w bieżącej sesji uruchamia asynchroniczne pobranie brandingu z Firestore.
  void ensurePublicBrandingFetched(
    String schoolId, {
    FirebaseFirestore? firestore,
  }) {
    final String cleanId = schoolId.trim();
    if (cleanId.isEmpty ||
        _fetchedRemoteSchoolIds.contains(cleanId) ||
        _pendingRemoteFetches.contains(cleanId)) {
      return;
    }
    if (firestore == null && !FirebaseBootstrap.isAvailable) {
      return;
    }
    _pendingRemoteFetches.add(cleanId);
    unawaited(
      fetchBrandingFromFirestore(cleanId, firestore: firestore).whenComplete(
        () => _pendingRemoteFetches.remove(cleanId),
      ),
    );
  }

  /// Zapisuje profil brandingu szkoły jazdy w pamięci podręcznej i `SharedPreferences`.
  Future<void> saveCustomBranding(
    OskSchoolBrandingModel branding, {
    SharedPreferences? prefs,
  }) async {
    final String rawKey = branding.schoolId.trim();
    final String normalizedKey = normalizeSchoolId(branding.schoolId);
    final OskSchoolBrandingModel stored = branding.copyWith(
      schoolId: rawKey.isNotEmpty ? rawKey : normalizedKey,
    );
    _customBrandings[normalizedKey] = stored;
    if (rawKey.isNotEmpty && rawKey != normalizedKey) {
      _customBrandings[rawKey] = stored;
    }
    if (branding.schoolCode.trim().isNotEmpty) {
      _customBrandings[normalizeSchoolId(branding.schoolCode)] = stored;
    }

    final SharedPreferences? targetPrefs = prefs ?? _prefs;
    if (targetPrefs != null) {
      _prefs = targetPrefs;
      final Map<String, Object?> encoded = <String, Object?>{
        for (final MapEntry<String, OskSchoolBrandingModel> e
            in _customBrandings.entries)
          e.key: e.value.toJson(),
      };
      await targetPrefs.setString(keyCustomBrandingsJson, jsonEncode(encoded));
    }
    notifyListeners();
  }

  /// Usuwa profil brandingu szkoły z lokalnej pamięci podręcznej.
  Future<void> removeCustomBranding(
    String schoolId, {
    SharedPreferences? prefs,
  }) async {
    final String rawKey = schoolId.trim();
    final String normalizedKey = normalizeSchoolId(schoolId);
    final bool removedRaw = _customBrandings.remove(rawKey) != null;
    final bool removedNorm = _customBrandings.remove(normalizedKey) != null;
    if (!removedRaw && !removedNorm) return;

    final SharedPreferences? targetPrefs = prefs ?? _prefs;
    if (targetPrefs != null) {
      _prefs = targetPrefs;
      final Map<String, Object?> encoded = <String, Object?>{
        for (final MapEntry<String, OskSchoolBrandingModel> e
            in _customBrandings.entries)
          e.key: e.value.toJson(),
      };
      await targetPrefs.setString(keyCustomBrandingsJson, jsonEncode(encoded));
    }
    notifyListeners();
  }

  /// Normalizuje identyfikator szkoły (2..16 znaków alfanumerycznych).
  static String normalizeSchoolId(String raw) {
    final String clean =
        raw.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (clean.isEmpty) return 'OSK';
    return clean.length > 16 ? clean.substring(0, 16) : clean;
  }

  /// Wyciąga `schoolId` z pełnego lub krótkiego kodu OSK
  /// (np. `OSK-AUTOSTART-B90-XXXX` -> `AUTOSTART`, `OSK-2026-XXXX` -> `2026`).
  static String? extractSchoolIdFromCode(String? rawCode) {
    if (rawCode == null || rawCode.trim().isEmpty) return null;
    final String trimmed = rawCode.trim();
    final String baseCode = trimmed.split('~').first.toUpperCase();
    final RegExp fullRegex = RegExp(
      r'^OSK-([A-Z0-9]{2,16})-[BACDT](?:30|90|180|365)-[A-Z0-9]{4}$',
    );
    final Match? fullMatch = fullRegex.firstMatch(baseCode);
    if (fullMatch != null) return fullMatch.group(1);

    final RegExp shortRegex = RegExp(r'^OSK-(\d{4})-[A-Z0-9]{4}$');
    final Match? shortMatch = shortRegex.firstMatch(baseCode);
    if (shortMatch != null) return shortMatch.group(1);

    final RegExp prefixRegex = RegExp(r'^OSK-([A-Z0-9]{2,16})');
    final Match? prefixMatch = prefixRegex.firstMatch(baseCode);
    if (prefixMatch != null) return prefixMatch.group(1);

    return normalizeSchoolId(baseCode);
  }

  /// Rozwiązuje profil `OskSchoolBrandingModel` na podstawie `schoolId`,
  /// `accessCode` lub `schoolName`. Zwraca `null`, gdy kursant nie ma aktywnego
  /// przypisania do szkoły jazdy.
  OskSchoolBrandingModel? resolveBranding({
    String? schoolId,
    String? schoolName,
    String? accessCode,
    OskSchoolBrandingModel? voucherBranding,
  }) {
    if (voucherBranding != null) {
      return voucherBranding;
    }

    // 1. Sprawdź czy kod zawiera osadzony token brandingu (~<base64url>).
    if (accessCode != null && accessCode.contains('~')) {
      final List<String> parts = accessCode.split('~');
      if (parts.length >= 2) {
        final OskSchoolBrandingModel? embedded =
            OskSchoolBrandingModel.tryDecodeVoucherMetadataToken(parts[1]);
        if (embedded != null) return embedded;
      }
    }

    final String? rawSchoolId =
        (schoolId != null && schoolId.trim().isNotEmpty)
            ? schoolId.trim()
            : null;
    final String? extractedId =
        extractSchoolIdFromCode(accessCode) ??
        (rawSchoolId != null ? normalizeSchoolId(rawSchoolId) : null);

    if (rawSchoolId != null) {
      final OskSchoolBrandingModel? directMatch = _customBrandings[rawSchoolId];
      if (directMatch != null) return directMatch;
    }

    if (extractedId != null) {
      final OskSchoolBrandingModel? custom = _customBrandings[extractedId];
      if (custom != null) return custom;
    }

    final String trimmedName = schoolName?.trim() ?? '';
    if (trimmedName.isNotEmpty) {
      for (final OskSchoolBrandingModel profile in allProfiles) {
        if (profile.schoolName.toLowerCase() == trimmedName.toLowerCase()) {
          return profile;
        }
      }
      final String fallbackId =
          rawSchoolId ?? extractedId ?? normalizeSchoolId(trimmedName);
      return OskSchoolBrandingModel(
        schoolId: fallbackId,
        schoolName: trimmedName,
      );
    }

    if (extractedId != null) {
      return OskSchoolBrandingModel(
        schoolId: rawSchoolId ?? extractedId,
        schoolName: 'OSK $extractedId',
      );
    }

    return null;
  }
}

/// Provider Riverpod wystawiający rejestr co-brandingu OSK.
final oskSchoolBrandingRegistryProvider =
    Provider<OskSchoolBrandingRegistry>((Ref ref) {
  final SharedPreferences? prefs = ref.watch(sharedPreferencesProvider);
  final OskSchoolBrandingRegistry registry = OskSchoolBrandingRegistry.instance;
  if (prefs != null) {
    registry.loadFromPrefs(prefs);
  }
  return registry;
});
