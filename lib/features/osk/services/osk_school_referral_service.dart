import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Statystyki marketingowe zbierania opinii 5★ Google Maps oraz poleceń szkoły OSK.
@immutable
class OskSchoolMarketingStats {
  final String schoolId;
  final int reviewClicksCount;
  final int referralsGeneratedCount;
  final DateTime? lastReviewClickAt;
  final DateTime? lastReferralAt;

  const OskSchoolMarketingStats({
    required this.schoolId,
    this.reviewClicksCount = 0,
    this.referralsGeneratedCount = 0,
    this.lastReviewClickAt,
    this.lastReferralAt,
  });

  OskSchoolMarketingStats copyWith({
    String? schoolId,
    int? reviewClicksCount,
    int? referralsGeneratedCount,
    DateTime? lastReviewClickAt,
    DateTime? lastReferralAt,
  }) {
    return OskSchoolMarketingStats(
      schoolId: schoolId ?? this.schoolId,
      reviewClicksCount: reviewClicksCount ?? this.reviewClicksCount,
      referralsGeneratedCount:
          referralsGeneratedCount ?? this.referralsGeneratedCount,
      lastReviewClickAt: lastReviewClickAt ?? this.lastReviewClickAt,
      lastReferralAt: lastReferralAt ?? this.lastReferralAt,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'schoolId': schoolId,
        'reviewClicksCount': reviewClicksCount,
        'referralsGeneratedCount': referralsGeneratedCount,
        if (lastReviewClickAt != null)
          'lastReviewClickAt': lastReviewClickAt!.toIso8601String(),
        if (lastReferralAt != null)
          'lastReferralAt': lastReferralAt!.toIso8601String(),
      };

  factory OskSchoolMarketingStats.fromJson(Map<String, Object?> json) {
    final Object? clicksRaw = json['reviewClicksCount'];
    final Object? referralsRaw = json['referralsGeneratedCount'];
    return OskSchoolMarketingStats(
      schoolId: (json['schoolId'] as String?)?.trim() ?? 'OSK',
      reviewClicksCount: clicksRaw is num ? clicksRaw.toInt() : 0,
      referralsGeneratedCount: referralsRaw is num ? referralsRaw.toInt() : 0,
      lastReviewClickAt: DateTime.tryParse(
        (json['lastReviewClickAt'] as String?) ?? '',
      ),
      lastReferralAt: DateTime.tryParse(
        (json['lastReferralAt'] as String?) ?? '',
      ),
    );
  }
}

/// Serwis obsługujący generator opinii 5★ Google Maps oraz program poleceń
/// kursantów dla partnerskich Ośrodków Szkolenia Kierowców (OSK).
class OskSchoolReferralService extends ChangeNotifier {
  static const String prefsKeyStats = 'osk_school_referral_stats_v1';

  static final OskSchoolReferralService instance =
      OskSchoolReferralService._internal();

  OskSchoolReferralService._internal();

  /// Izolowana instancja do testów jednostkowych i widżetowych.
  @visibleForTesting
  OskSchoolReferralService.detached({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;
  bool _loaded = false;
  final Map<String, OskSchoolMarketingStats> _statsBySchool =
      <String, OskSchoolMarketingStats>{};

  Future<void> loadFromPrefs(SharedPreferences prefs) async {
    _prefs = prefs;
    if (_loaded) return;
    _loaded = true;
    final String? raw = prefs.getString(prefsKeyStats);
    if (raw == null || raw.trim().isEmpty) return;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      _statsBySchool.clear();
      for (final MapEntry<Object?, Object?> entry in decoded.entries) {
        if (entry.key is! String || entry.value is! Map) continue;
        final String key = (entry.key as String).trim().toUpperCase();
        final OskSchoolMarketingStats stats = OskSchoolMarketingStats.fromJson(
          (entry.value as Map).cast<String, Object?>(),
        );
        _statsBySchool[key] = stats;
      }
      notifyListeners();
    } catch (_) {
      // Ignorujemy uszkodzony zapis JSON i zachowujemy pusty stan.
    }
  }

  Future<void> _saveToPrefs() async {
    final SharedPreferences prefs =
        _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    final Map<String, Object?> encoded = <String, Object?>{
      for (final MapEntry<String, OskSchoolMarketingStats> entry
          in _statsBySchool.entries)
        entry.key: entry.value.toJson(),
    };
    await prefs.setString(prefsKeyStats, jsonEncode(encoded));
  }

  String _normalizeSchoolKey(String schoolId) {
    final String cleaned =
        OskSchoolBrandingRegistry.normalizeSchoolId(schoolId);
    return cleaned.isEmpty ? 'OSK' : cleaned;
  }

  /// Zwraca statystyki kliknięć opinii 5★ i poleceń dla wybranego OSK.
  OskSchoolMarketingStats statsForSchool(String schoolId) {
    final String key = _normalizeSchoolKey(schoolId);
    return _statsBySchool[key] ?? OskSchoolMarketingStats(schoolId: key);
  }

  /// Zwraca zagregowane statystyki ze wszystkich szkół w pamięci lokalnej.
  OskSchoolMarketingStats get aggregateStats {
    int totalClicks = 0;
    int totalReferrals = 0;
    DateTime? latestClick;
    DateTime? latestReferral;
    for (final OskSchoolMarketingStats s in _statsBySchool.values) {
      totalClicks += s.reviewClicksCount;
      totalReferrals += s.referralsGeneratedCount;
      if (s.lastReviewClickAt != null &&
          (latestClick == null || s.lastReviewClickAt!.isAfter(latestClick))) {
        latestClick = s.lastReviewClickAt;
      }
      if (s.lastReferralAt != null &&
          (latestReferral == null ||
              s.lastReferralAt!.isAfter(latestReferral))) {
        latestReferral = s.lastReferralAt;
      }
    }
    return OskSchoolMarketingStats(
      schoolId: 'ALL',
      reviewClicksCount: totalClicks,
      referralsGeneratedCount: totalReferrals,
      lastReviewClickAt: latestClick,
      lastReferralAt: latestReferral,
    );
  }

  /// Buduje docelowy adres URL wizytówki Google Maps szkoły jazdy.
  Uri buildGoogleMapsReviewUri(OskSchoolBrandingModel branding) {
    final String rawUrl = branding.googleMapsReviewUrl.trim();
    if (rawUrl.isNotEmpty) {
      final Uri? parsed = Uri.tryParse(rawUrl);
      if (parsed != null &&
          (parsed.scheme == 'https' || parsed.scheme == 'http') &&
          parsed.host.isNotEmpty) {
        return parsed;
      }
    }
    final String query = '${branding.schoolName} ${branding.city}'.trim();
    return Uri.https(
      'www.google.com',
      '/maps/search/',
      <String, String>{
        'api': '1',
        'query': query.isEmpty ? 'Szkoła Jazdy OSK' : query,
      },
    );
  }

  /// Generuje unikalny, krótki kod polecający kursanta dla wybranej szkoły OSK.
  String generateStudentReferralCode({
    required String schoolId,
    required String studentName,
    String? pkkNumber,
  }) {
    final String schoolTag = _normalizeSchoolKey(schoolId);
    final String shortSchool =
        schoolTag.length > 8 ? schoolTag.substring(0, 8) : schoolTag;
    final String seed =
        '$schoolTag|${studentName.trim().toLowerCase()}|${(pkkNumber ?? '').trim()}';
    final Digest digest = sha256.convert(utf8.encode(seed));
    final String hashPart =
        digest.toString().substring(0, 4).toUpperCase();
    return 'POLEC-$shortSchool-$hashPart';
  }

  /// Tworzy gotową, estetyczną wiadomość polecającą szkołę jazdy znajomemu.
  String buildReferralInvitationMessage({
    required OskSchoolBrandingModel branding,
    required String studentName,
    String? referralCode,
  }) {
    final String code = (referralCode != null && referralCode.trim().isNotEmpty)
        ? referralCode.trim()
        : generateStudentReferralCode(
            schoolId: branding.schoolId,
            studentName: studentName,
          );
    final StringBuffer buffer = StringBuffer()
      ..writeln('Cześć! 🚗 Robię prawo jazdy w ${branding.schoolName} (${branding.city}) i szczerze polecam tę szkołę!')
      ..writeln('Mają świetny kurs teoretyczny 30h z testami WORD 2026 oraz profesjonalnych instruktorów.')
      ..writeln()
      ..writeln('🎁 Bonus: ${branding.effectiveReferralBonusText}')
      ..writeln('🔑 Mój kod polecający przy zapisie: $code');
    if (branding.websiteUrl.trim().isNotEmpty) {
      buffer.writeln('🌐 Strona szkoły: ${branding.websiteUrl.trim()}');
    }
    if (branding.phoneNumber.trim().isNotEmpty) {
      buffer.writeln('📞 Kontakt do biura OSK: ${branding.phoneNumber.trim()}');
    }
    return buffer.toString().trim();
  }

  /// Rejestruje kliknięcie w przycisk oceny 5★ Google Maps i otwiera wizytówkę.
  Future<bool> recordReviewClick({
    required OskSchoolBrandingModel branding,
    Future<bool> Function(Uri uri)? urlLauncher,
  }) async {
    final String key = _normalizeSchoolKey(branding.schoolId);
    final OskSchoolMarketingStats current = statsForSchool(key);
    _statsBySchool[key] = current.copyWith(
      reviewClicksCount: current.reviewClicksCount + 1,
      lastReviewClickAt: DateTime.now(),
    );
    notifyListeners();
    await _saveToPrefs();

    final Uri targetUri = buildGoogleMapsReviewUri(branding);
    try {
      if (urlLauncher != null) {
        return await urlLauncher(targetUri);
      }
      return await launchUrl(
        targetUri,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }

  /// Generuje wiadomość polecającą, inkrementuje licznik poleceń w statystykach OSK i zapisuje stan.
  Future<String> generateAndRecordReferral({
    required OskSchoolBrandingModel branding,
    required String studentName,
    String? pkkNumber,
  }) async {
    final String key = _normalizeSchoolKey(branding.schoolId);
    final String code = generateStudentReferralCode(
      schoolId: key,
      studentName: studentName,
      pkkNumber: pkkNumber,
    );
    final String message = buildReferralInvitationMessage(
      branding: branding,
      studentName: studentName,
      referralCode: code,
    );

    final OskSchoolMarketingStats current = statsForSchool(key);
    _statsBySchool[key] = current.copyWith(
      referralsGeneratedCount: current.referralsGeneratedCount + 1,
      lastReferralAt: DateTime.now(),
    );
    notifyListeners();
    await _saveToPrefs();
    return message;
  }

  @visibleForTesting
  void resetForTesting() {
    _statsBySchool.clear();
    _loaded = false;
    notifyListeners();
  }
}

/// Provider Riverpod udostępniający serwis opinii 5★ i poleceń szkoły OSK.
final oskSchoolReferralServiceProvider =
    Provider<OskSchoolReferralService>((Ref ref) {
  final SharedPreferences? prefs = ref.watch(sharedPreferencesProvider);
  final OskSchoolReferralService service = OskSchoolReferralService.instance;
  if (prefs != null) {
    service.loadFromPrefs(prefs);
  }
  return service;
});
