import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pełny model identyfikacji wizualnej (Co-Branding / White-Label)
/// partnerskiego Ośrodka Szkolenia Kierowców (OSK).
@immutable
class OskSchoolBrandingModel {
  final String schoolId;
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
    required this.schoolName,
    this.city = 'Polska',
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
    final String rawName =
        (json['schoolName'] as String?)?.trim() ?? 'Szkoła Jazdy OSK';
    final Object? colorRaw = json['accentColorHex'];
    final int colorHex = colorRaw is num ? colorRaw.toInt() : 0xFF2563EB;

    return OskSchoolBrandingModel(
      schoolId: rawId.isEmpty ? 'OSK' : rawId,
      schoolName: rawName.isEmpty ? 'Szkoła Jazdy OSK' : rawName,
      city: (json['city'] as String?)?.trim() ?? 'Polska',
      oskRegistryNumber: (json['oskRegistryNumber'] as String?)?.trim() ?? '',
      phoneNumber: (json['phoneNumber'] as String?)?.trim() ?? '',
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

/// Katalog predefiniowanych profili demonstracyjnych OSK oraz trwały rejestr
/// własnych profili White-Label konfigurowanych w Panelu Administracyjnym OSK.
class OskSchoolBrandingRegistry extends ChangeNotifier {
  static const String keyCustomBrandingsJson =
      'osk_custom_school_brandings_v1';

  static final OskSchoolBrandingRegistry instance =
      OskSchoolBrandingRegistry._internal();

  OskSchoolBrandingRegistry._internal();

  /// Konstruktor izolowanej instancji do testów jednostkowych i widżetowych.
  @visibleForTesting
  OskSchoolBrandingRegistry.detached();

  /// Wbudowane profile demonstracyjne polskich Ośrodków Szkolenia Kierowców.
  static const List<OskSchoolBrandingModel> demoProfiles =
      <OskSchoolBrandingModel>[
    OskSchoolBrandingModel(
      schoolId: 'AUTOSTART',
      schoolName: 'OSK Auto-Start Szkolenie Kierowców',
      city: 'Wrocław',
      oskRegistryNumber: '00421464P',
      phoneNumber: '+48 71 780 42 10',
      email: 'biuro@osk-autostart.pl',
      websiteUrl: 'https://osk-autostart.pl',
      address: 'ul. Piłsudskiego 74, 50-020 Wrocław',
      leadInstructorName: 'mgr inż. Piotr Nowak',
      accentColorHex: 0xFF2563EB,
      logoInitials: 'AS',
      googleMapsReviewUrl: 'https://g.page/r/osk-autostart-wroclaw/review',
      referralBonusText:
          'Poleć nasz OSK znajomemu – otrzymasz 1 godzinę jazdy doszkalającej przed WORD gratis!',
    ),
    OskSchoolBrandingModel(
      schoolId: 'EXPERT',
      schoolName: 'OSK Expert Prawo Jazdy',
      city: 'Kraków',
      oskRegistryNumber: '00181261P',
      phoneNumber: '+48 12 411 88 30',
      email: 'kontakt@oskexpert.krakow.pl',
      websiteUrl: 'https://oskexpert.krakow.pl',
      address: 'al. Jana Pawła II 41, 31-864 Kraków',
      leadInstructorName: 'mgr Tomasz Zieliński',
      accentColorHex: 0xFF0EA5E9,
      logoInitials: 'EX',
    ),
    OskSchoolBrandingModel(
      schoolId: 'MOTOPL',
      schoolName: 'OSK Moto-PL Akademia Jazdy',
      city: 'Warszawa',
      oskRegistryNumber: '00541465P',
      phoneNumber: '+48 22 632 90 15',
      email: 'biuro@moto-pl.edu.pl',
      websiteUrl: 'https://moto-pl.edu.pl',
      address: 'ul. Puławska 145, 02-715 Warszawa',
      leadInstructorName: 'inż. Marek Kowalczyk',
      accentColorHex: 0xFF10B981,
      logoInitials: 'MP',
    ),
    OskSchoolBrandingModel(
      schoolId: 'MASTER',
      schoolName: 'OSK Master Drive',
      city: 'Poznań',
      oskRegistryNumber: '00313064P',
      phoneNumber: '+48 61 847 22 05',
      email: 'szkolenia@masterdrive.poznan.pl',
      websiteUrl: 'https://masterdrive.poznan.pl',
      address: 'ul. Głogowska 82, 60-741 Poznań',
      leadInstructorName: 'mgr Anna Wiśniewska',
      accentColorHex: 0xFF8B5CF6,
      logoInitials: 'MD',
    ),
    OskSchoolBrandingModel(
      schoolId: 'RONDO',
      schoolName: 'OSK Rondo Pomorze',
      city: 'Gdańsk',
      oskRegistryNumber: '00292261P',
      phoneNumber: '+48 58 341 77 12',
      email: 'biuro@oskrondo.gda.pl',
      websiteUrl: 'https://oskrondo.gda.pl',
      address: 'al. Grunwaldzka 102, 80-244 Gdańsk',
      leadInstructorName: 'instr. Krzysztof Mazur',
      accentColorHex: 0xFFF59E0B,
      logoInitials: 'RN',
    ),
    OskSchoolBrandingModel(
      schoolId: '2026',
      schoolName: 'OSK Partner 2026',
      city: 'Warszawa',
      oskRegistryNumber: '00011465P',
      phoneNumber: '+48 22 500 20 26',
      email: 'partner@naukajazdy.pl',
      websiteUrl: 'https://naukajazdy.pl',
      address: 'ul. Marszałkowska 100, 00-026 Warszawa',
      leadInstructorName: 'mgr inż. Jan Kowalski',
      accentColorHex: 0xFF2563EB,
      logoInitials: '26',
    ),
  ];

  static final Map<String, OskSchoolBrandingModel> _demoMap =
      <String, OskSchoolBrandingModel>{
    for (final OskSchoolBrandingModel p in demoProfiles)
      p.schoolId.toUpperCase(): p,
  };

  final Map<String, OskSchoolBrandingModel> _customBrandings =
      <String, OskSchoolBrandingModel>{};

  SharedPreferences? _prefs;
  bool _loaded = false;

  Map<String, OskSchoolBrandingModel> get customBrandings =>
      Map<String, OskSchoolBrandingModel>.unmodifiable(_customBrandings);

  /// Zwraca połączony katalog szkół (niestandardowe nadpisują profile demo).
  List<OskSchoolBrandingModel> get allProfiles {
    final Map<String, OskSchoolBrandingModel> merged =
        <String, OskSchoolBrandingModel>{
      ..._demoMap,
      ..._customBrandings,
    };
    return merged.values.toList(growable: false);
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
              _customBrandings[model.schoolId.toUpperCase()] = model;
            }
          }
        }
      } catch (_) {
        // Ignorujemy uszkodzony zapis JSON i pozostawiamy katalog demo.
      }
    }
    _loaded = true;
    notifyListeners();
  }

  /// Zapisuje własny profil brandingu szkoły jazdy (z Panelu Admina OSK
  /// lub zdekodowany z vouchera).
  Future<void> saveCustomBranding(
    OskSchoolBrandingModel branding, {
    SharedPreferences? prefs,
  }) async {
    final String key = normalizeSchoolId(branding.schoolId);
    final OskSchoolBrandingModel normalized = branding.copyWith(schoolId: key);
    _customBrandings[key] = normalized;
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

  /// Usuwa niestandardowy profil brandingu (przywracając domyślny lub demo).
  Future<void> removeCustomBranding(
    String schoolId, {
    SharedPreferences? prefs,
  }) async {
    final String key = normalizeSchoolId(schoolId);
    if (!_customBrandings.containsKey(key)) return;
    _customBrandings.remove(key);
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

    final String? extractedId =
        extractSchoolIdFromCode(accessCode) ??
        (schoolId != null && schoolId.trim().isNotEmpty
            ? normalizeSchoolId(schoolId)
            : null);

    if (extractedId != null) {
      final OskSchoolBrandingModel? custom = _customBrandings[extractedId];
      if (custom != null) return custom;
      final OskSchoolBrandingModel? demo = _demoMap[extractedId];
      if (demo != null) return demo;
    }

    final String trimmedName = schoolName?.trim() ?? '';
    if (trimmedName.isNotEmpty) {
      for (final OskSchoolBrandingModel profile in allProfiles) {
        if (profile.schoolName.toLowerCase() == trimmedName.toLowerCase()) {
          return profile;
        }
      }
      final String fallbackId =
          extractedId ?? normalizeSchoolId(trimmedName);
      return OskSchoolBrandingModel(
        schoolId: fallbackId,
        schoolName: trimmedName,
      );
    }

    if (extractedId != null) {
      return OskSchoolBrandingModel(
        schoolId: extractedId,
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
