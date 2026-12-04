import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:cloud_functions/cloud_functions.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Status lokalnej oraz chmurowej weryfikacji Vouchera OSK.
enum OskVoucherValidationStatus {
  valid,
  invalidFormat,
  invalidChecksum,
  expired,
  alreadyRedeemed,
  notFound,
  unauthenticated,
  networkError,
}

/// Funkcje odblokowywane przez Voucher OSK (PRO + E-Kurs OSK).
enum OskVoucherFeature {
  allThematicCategories22(
    'Wszystkie 22 działy tematyczne (3549 pytań WORD)',
  ),
  unlimitedWordExams(
    'Nielimitowane egzaminy państwowe WORD 1:1',
  ),
  aiInstructor(
    'AI Instruktor — nieograniczone wyjaśnienia',
  ),
  top100Traps(
    'Top 100 Pułapek Egzaminacyjnych WORD',
  ),
  offlineMode(
    'Tryb 100% Offline (paczki zdjęć i wideo)',
  ),
  oskLectures15Modules(
    '15 Modułów E-Wykładów OSK (30h lekcyjnych)',
  ),
  oskInternalExam(
    'Egzamin Wewnętrzny OSK z protokołem A4',
  );

  final String labelPl;
  const OskVoucherFeature(this.labelPl);
}

/// Metadane partnerskiej Szkoły Jazdy (OSK) powiązanej z kodem.
@immutable
class OskSchoolMetadata {
  final String schoolId;
  final String schoolName;
  final String city;
  final String badgeText;
  final int accentColorHex;

  const OskSchoolMetadata({
    required this.schoolId,
    required this.schoolName,
    this.city = 'Polska',
    this.badgeText = 'OSK',
    this.accentColorHex = 0xFF2563EB,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'schoolId': schoolId,
        'schoolName': schoolName,
        'city': city,
        'badgeText': badgeText,
        'accentColorHex': accentColorHex,
      };

  factory OskSchoolMetadata.fromJson(Map<String, dynamic> json) {
    return OskSchoolMetadata(
      schoolId: (json['schoolId'] as String?) ?? 'OSK',
      schoolName: (json['schoolName'] as String?) ?? 'Szkoła Jazdy OSK',
      city: (json['city'] as String?) ?? 'Polska',
      badgeText: (json['badgeText'] as String?) ?? 'OSK',
      accentColorHex: (json['accentColorHex'] as num?)?.toInt() ?? 0xFF2563EB,
    );
  }
}

/// Zdekodowany ładunek Vouchera OSK po pozytywnej weryfikacji formatu i sumy kontrolnej.
@immutable
class OskVoucherPayload {
  final String normalizedCode;
  final String schoolId;
  final String schoolName;
  final LicenseCategory licenseCategory;
  final int durationDays;
  final DateTime? expiresAt;
  final List<OskVoucherFeature> unlockedFeatures;
  final OskSchoolMetadata schoolMetadata;
  final OskSchoolBrandingModel? schoolBranding;
  final bool isShortFormat;

  const OskVoucherPayload({
    required this.normalizedCode,
    required this.schoolId,
    required this.schoolName,
    required this.licenseCategory,
    required this.durationDays,
    this.expiresAt,
    this.unlockedFeatures = OskVoucherFeature.values,
    required this.schoolMetadata,
    this.schoolBranding,
    this.isShortFormat = false,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'normalizedCode': normalizedCode,
        'schoolId': schoolId,
        'schoolName': schoolName,
        'licenseCategory': licenseCategory.code,
        'durationDays': durationDays,
        'expiresAtMs': expiresAt?.millisecondsSinceEpoch,
        'schoolMetadata': schoolMetadata.toJson(),
        if (schoolBranding != null) 'schoolBranding': schoolBranding!.toJson(),
        'isShortFormat': isShortFormat,
      };

  factory OskVoucherPayload.fromJson(Map<String, dynamic> json) {
    final String catCode = (json['licenseCategory'] as String?) ?? 'B';
    final LicenseCategory category = LicenseCategory.values.firstWhere(
      (LicenseCategory c) => c.code == catCode,
      orElse: () => LicenseCategory.b,
    );
    final int? expMs = (json['expiresAtMs'] as num?)?.toInt();
    final Map<String, dynamic>? metaMap =
        json['schoolMetadata'] as Map<String, dynamic>?;
    final Map<String, dynamic>? brandingMap =
        json['schoolBranding'] as Map<String, dynamic>?;
    final String schoolId = (json['schoolId'] as String?) ?? 'OSK';
    final String schoolName =
        (json['schoolName'] as String?) ?? 'Szkoła Jazdy OSK';

    return OskVoucherPayload(
      normalizedCode: (json['normalizedCode'] as String?) ?? '',
      schoolId: schoolId,
      schoolName: schoolName,
      licenseCategory: category,
      durationDays: (json['durationDays'] as num?)?.toInt() ?? 90,
      expiresAt:
          expMs != null ? DateTime.fromMillisecondsSinceEpoch(expMs) : null,
      schoolMetadata: metaMap != null
          ? OskSchoolMetadata.fromJson(metaMap)
          : OskSchoolMetadata(schoolId: schoolId, schoolName: schoolName),
      schoolBranding: brandingMap != null
          ? OskSchoolBrandingModel.fromJson(
              brandingMap.cast<String, Object?>(),
            )
          : null,
      isShortFormat: (json['isShortFormat'] as bool?) ?? false,
    );
  }
}

/// Wynik walidacji kodu OSK (offline lub z chmury).
@immutable
class OskVoucherValidationResult {
  final OskVoucherValidationStatus status;
  final OskVoucherPayload? payload;
  final String? errorMessagePl;
  final bool verifiedOnline;

  const OskVoucherValidationResult({
    required this.status,
    this.payload,
    this.errorMessagePl,
    this.verifiedOnline = false,
  });

  bool get isValid =>
      status == OskVoucherValidationStatus.valid && payload != null;
}

/// Zapisana informacja o aktywowanym voucherze kursanta.
@immutable
class OskActiveVoucherRecord {
  final OskVoucherPayload payload;
  final String studentFullName;
  final String? pkkNumber;
  final DateTime redeemedAt;
  final DateTime proExpiresAt;

  const OskActiveVoucherRecord({
    required this.payload,
    required this.studentFullName,
    this.pkkNumber,
    required this.redeemedAt,
    required this.proExpiresAt,
  });

  bool isActiveAt(DateTime now) => now.isBefore(proExpiresAt);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'payload': payload.toJson(),
        'studentFullName': studentFullName,
        'pkkNumber': pkkNumber,
        'redeemedAtMs': redeemedAt.millisecondsSinceEpoch,
        'proExpiresAtMs': proExpiresAt.millisecondsSinceEpoch,
      };

  factory OskActiveVoucherRecord.fromJson(Map<String, dynamic> json) {
    return OskActiveVoucherRecord(
      payload: OskVoucherPayload.fromJson(
        (json['payload'] as Map<String, dynamic>?) ?? <String, dynamic>{},
      ),
      studentFullName: (json['studentFullName'] as String?) ?? '',
      pkkNumber: json['pkkNumber'] as String?,
      redeemedAt: DateTime.fromMillisecondsSinceEpoch(
        (json['redeemedAtMs'] as num?)?.toInt() ?? 0,
      ),
      proExpiresAt: DateTime.fromMillisecondsSinceEpoch(
        (json['proExpiresAtMs'] as num?)?.toInt() ?? 0,
      ),
    );
  }
}

/// Wynik pełnej aktywacji Vouchera OSK.
@immutable
class OskVoucherRedemptionResult {
  final bool success;
  final OskVoucherValidationResult validation;
  final OskActiveVoucherRecord? record;
  final String? errorMessagePl;

  const OskVoucherRedemptionResult({
    required this.success,
    required this.validation,
    this.record,
    this.errorMessagePl,
  });
}

/// Wyjątek zgłaszany przez chmurowy adapter voucherów OSK przy błędzie weryfikacji.
@immutable
class OskVoucherCloudException implements Exception {
  final OskVoucherValidationStatus status;
  final String messagePl;

  const OskVoucherCloudException({
    required this.status,
    required this.messagePl,
  });

  @override
  String toString() => 'OskVoucherCloudException($status): $messagePl';
}

/// Odpowiedź serwera Cloud Functions po pomyślnej, jednorazowej realizacji vouchera.
@immutable
class OskVoucherRemoteRedeemResult {
  final OskVoucherPayload payload;
  final DateTime? proExpiresAt;

  const OskVoucherRemoteRedeemResult({
    required this.payload,
    this.proExpiresAt,
  });
}

/// Pojedynczy kod OSK wygenerowany po stronie serwera przez `issueOskVoucherBatch`.
@immutable
class OskIssuedVoucherItem {
  final String voucherId;
  final String code;
  final LicenseCategory licenseCategory;
  final int durationDays;
  final DateTime? expiresAt;

  const OskIssuedVoucherItem({
    required this.voucherId,
    required this.code,
    required this.licenseCategory,
    required this.durationDays,
    this.expiresAt,
  });
}

/// Wynik serwerowego wygenerowania paczki kodów OSK przez `issueOskVoucherBatch`.
@immutable
class OskIssueVoucherBatchResult {
  final String schoolId;
  final String batchId;
  final int count;
  final int remainingAvailableVouchers;
  final List<OskIssuedVoucherItem> codes;

  const OskIssueVoucherBatchResult({
    required this.schoolId,
    required this.batchId,
    required this.count,
    required this.remainingAvailableVouchers,
    required this.codes,
  });
}

/// Interfejs adaptera chmurowego do weryfikacji online, generowania paczek i rejestracji aktywacji w Panelu OSK.
abstract interface class OskVoucherCloudAdapter {
  Future<OskVoucherValidationResult?> verifyVoucherOnline(
    String normalizedCode,
  );

  Future<bool> registerRedemption({
    required OskVoucherPayload payload,
    required String studentFullName,
    String? pkkNumber,
    required DateTime redeemedAt,
  });

  Future<OskIssueVoucherBatchResult> issueVoucherBatch({
    required String schoolId,
    required int count,
    LicenseCategory category = LicenseCategory.b,
    int durationDays = 90,
    int expiresInDays = 365,
    String? batchLabel,
  });
}

/// Adapter trybu testowego dla voucherów OSK.
///
/// UWAGA BEZPIECZEŃSTWA: Ten adapter działa wyłącznie lokalnie w testach
/// i NIE zapewnia kryptograficznej weryfikacji jednorazowości kodów ani ochrony
/// przed ponownym użyciem. W środowisku produkcyjnym używany jest wyłącznie
/// [FirebaseFunctionsOskVoucherCloudAdapter].
@visibleForTesting
class LocalDemoOskVoucherCloudAdapter implements OskVoucherCloudAdapter {
  const LocalDemoOskVoucherCloudAdapter();

  /// Wylicza deterministyczny znacznik kontrolny formatu wyłącznie dla podglądu
  /// testowego oraz wykrywania literówek (bez sekretu kryptograficznego w kliencie).
  @visibleForTesting
  static String computeDemoFormatTag(String input, {required int length}) {
    return OskVoucherService._computeFormatTag(input, length: length);
  }

  /// Pomocnicza walidacja formatu i lokalnego znacznika testowego (bez gwarancji kryptograficznych).
  @visibleForTesting
  OskVoucherValidationResult validateDemoFormat(String rawCode) {
    return OskVoucherService.instance.validateCodeOffline(rawCode);
  }

  @override
  Future<OskVoucherValidationResult?> verifyVoucherOnline(
    String normalizedCode,
  ) async {
    return null;
  }

  @override
  Future<bool> registerRedemption({
    required OskVoucherPayload payload,
    required String studentFullName,
    String? pkkNumber,
    required DateTime redeemedAt,
  }) async {
    return true;
  }

  @override
  Future<OskIssueVoucherBatchResult> issueVoucherBatch({
    required String schoolId,
    required int count,
    LicenseCategory category = LicenseCategory.b,
    int durationDays = 90,
    int expiresInDays = 365,
    String? batchLabel,
  }) async {
    final DateTime now = DateTime.now();
    final DateTime expiresAt = now.add(Duration(days: expiresInDays));
    final List<OskIssuedVoucherItem> items = <OskIssuedVoucherItem>[];
    final Set<String> seen = <String>{};
    int seq = 0;
    for (int i = 0; i < count; i++) {
      String code;
      do {
        seq++;
        code = OskVoucherService.generateBatchVoucherCode(
          schoolId: schoolId,
          sequenceIndex: seq,
          category: category,
          durationDays: durationDays,
        );
      } while (seen.contains(code));
      seen.add(code);
      items.add(
        OskIssuedVoucherItem(
          voucherId: 'test_voucher_${now.microsecondsSinceEpoch}_$i',
          code: code,
          licenseCategory: category,
          durationDays: durationDays,
          expiresAt: expiresAt,
        ),
      );
    }
    return OskIssueVoucherBatchResult(
      schoolId: schoolId,
      batchId: 'test_batch_${now.millisecondsSinceEpoch}',
      count: items.length,
      remainingAvailableVouchers: 0,
      codes: List<OskIssuedVoucherItem>.unmodifiable(items),
    );
  }
}

/// Alias wstecznej kompatybilności dla testów jednostkowych (bez gwarancji kryptograficznych).
@visibleForTesting
class LocalOfflineOskVoucherCloudAdapter
    extends LocalDemoOskVoucherCloudAdapter {
  const LocalOfflineOskVoucherCloudAdapter();
}

/// Produkcyjny adapter voucherów OSK wywołujący Cloud Function `redeemOskVoucher`.
class FirebaseFunctionsOskVoucherCloudAdapter
    implements OskVoucherCloudAdapter {
  final FirebaseFunctions? _functions;
  final Duration timeout;

  @visibleForTesting
  final Future<Map<String, dynamic>> Function(
    String functionName,
    Map<String, dynamic> parameters,
  )? callOverride;

  FirebaseFunctionsOskVoucherCloudAdapter({
    FirebaseFunctions? functions,
    this.timeout = const Duration(seconds: 15),
    @visibleForTesting this.callOverride,
  }) : _functions = functions;

  static OskIssueVoucherBatchResult parseIssueBatchResponse(
    Map<String, dynamic> data, {
    required String fallbackSchoolId,
    required LicenseCategory fallbackCategory,
    required int fallbackDurationDays,
  }) {
    final List<OskIssuedVoucherItem> issuedItems = <OskIssuedVoucherItem>[];
    final Object? rawCodes = data['codes'];
    if (rawCodes is List) {
      for (final Object? entry in rawCodes) {
        if (entry is! Map) continue;
        final Map<String, dynamic> itemMap = entry.map<String, dynamic>(
          (Object? k, Object? v) => MapEntry<String, dynamic>(k.toString(), v),
        );
        final String code = ((itemMap['code'] as String?) ?? '').trim();
        if (code.isEmpty) continue;
        final String rawCat =
            ((itemMap['licenseCategory'] as String?) ?? fallbackCategory.code)
                .trim()
                .toUpperCase();
        final LicenseCategory parsedCat = LicenseCategory.values.firstWhere(
          (LicenseCategory c) => c.code == rawCat,
          orElse: () => fallbackCategory,
        );
        final int itemDuration =
            (itemMap['durationDays'] as num?)?.toInt() ?? fallbackDurationDays;
        final String? expiresIso = itemMap['expiresAtIso'] as String?;
        issuedItems.add(
          OskIssuedVoucherItem(
            voucherId: ((itemMap['voucherId'] as String?) ?? '').trim(),
            code: code,
            licenseCategory: parsedCat,
            durationDays: itemDuration,
            expiresAt: expiresIso != null ? DateTime.tryParse(expiresIso) : null,
          ),
        );
      }
    }

    return OskIssueVoucherBatchResult(
      schoolId: ((data['schoolId'] as String?) ?? fallbackSchoolId).trim(),
      batchId: ((data['batchId'] as String?) ?? '').trim(),
      count: (data['count'] as num?)?.toInt() ?? issuedItems.length,
      remainingAvailableVouchers:
          (data['remainingAvailableVouchers'] as num?)?.toInt() ?? 0,
      codes: List<OskIssuedVoucherItem>.unmodifiable(issuedItems),
    );
  }

  /// Mapuje kody błędów Firebase Cloud Functions na czytelne statusy i komunikaty PL.
  @visibleForTesting
  static OskVoucherValidationResult mapFirebaseFunctionsError(
    String code, {
    String? serverMessage,
  }) {
    final String trimmedServer = serverMessage?.trim() ?? '';
    return switch (code.trim().toLowerCase()) {
      'already-exists' || 'already-used' => const OskVoucherValidationResult(
          status: OskVoucherValidationStatus.alreadyRedeemed,
          errorMessagePl:
              'Ten kod OSK został już wykorzystany na innym koncie lub urządzeniu.',
          verifiedOnline: true,
        ),
      'not-found' => const OskVoucherValidationResult(
          status: OskVoucherValidationStatus.notFound,
          errorMessagePl:
              'Nie znaleziono takiego kodu OSK w bazie szkoły jazdy.',
          verifiedOnline: true,
        ),
      'failed-precondition' => OskVoucherValidationResult(
          status: OskVoucherValidationStatus.expired,
          errorMessagePl: trimmedServer.isNotEmpty
              ? trimmedServer
              : 'Ten kod OSK stracił ważność lub został unieważniony przez szkołę.',
          verifiedOnline: true,
        ),
      'unauthenticated' => const OskVoucherValidationResult(
          status: OskVoucherValidationStatus.unauthenticated,
          errorMessagePl:
              'Zaloguj się do swojego konta, aby aktywować kod OSK online.',
          verifiedOnline: true,
        ),
      'invalid-argument' => OskVoucherValidationResult(
          status: OskVoucherValidationStatus.invalidFormat,
          errorMessagePl: trimmedServer.isNotEmpty
              ? trimmedServer
              : 'Nieprawidłowy format kodu OSK lub numeru PKK.',
          verifiedOnline: true,
        ),
      'unavailable' || 'deadline-exceeded' => const OskVoucherValidationResult(
          status: OskVoucherValidationStatus.networkError,
          errorMessagePl:
              'Brak połączenia z serwerem. Sprawdź internet i spróbuj ponownie.',
        ),
      _ => const OskVoucherValidationResult(
          status: OskVoucherValidationStatus.networkError,
          errorMessagePl:
              'Nie udało się zweryfikować kodu OSK na serwerze. Spróbuj ponownie.',
        ),
    };
  }

  @override
  Future<OskVoucherValidationResult?> verifyVoucherOnline(
    String normalizedCode,
  ) async {
    // Jednorazowy voucher nie może być zużyty na etapie podglądu — właściwa
    // transakcja serwerowa wykonuje się w `redeemVoucherOnServer`.
    return null;
  }

  /// Wykonuje atomową transakcję realizacji jednorazowego vouchera po stronie serwera.
  Future<OskVoucherRemoteRedeemResult> redeemVoucherOnServer({
    required OskVoucherPayload payload,
    required String studentFullName,
    String? pkkNumber,
  }) async {
    if (callOverride == null && !FirebaseBootstrap.isAvailable) {
      throw const OskVoucherCloudException(
        status: OskVoucherValidationStatus.networkError,
        messagePl:
            'Usługa chmurowa Firebase jest niedostępna. Sprawdź połączenie z internetem.',
      );
    }

    final Map<String, dynamic> requestParams = <String, dynamic>{
      'code': payload.normalizedCode,
      'studentFullName': studentFullName,
      if (pkkNumber != null && pkkNumber.trim().isNotEmpty)
        'pkkNumber': pkkNumber.trim(),
    };

    try {
      final Map<String, dynamic> data;
      if (callOverride != null) {
        data = await callOverride!('redeemOskVoucher', requestParams)
            .timeout(timeout);
      } else {
        final HttpsCallable callable =
            (_functions ?? FirebaseFunctions.instance)
                .httpsCallable('redeemOskVoucher');
        final HttpsCallableResult<dynamic> result =
            await callable.call<dynamic>(requestParams).timeout(timeout);
        final Object? rawData = result.data;
        if (rawData is Map) {
          data = rawData.map<String, dynamic>(
            (Object? key, Object? value) =>
                MapEntry<String, dynamic>(key.toString(), value),
          );
        } else {
          data = <String, dynamic>{};
        }
      }

      final String schoolId =
          ((data['schoolId'] as String?) ?? payload.schoolId).trim();
      final String resolvedSchoolId =
          schoolId.isNotEmpty ? schoolId : payload.schoolId;
      final String schoolName =
          ((data['schoolName'] as String?) ?? payload.schoolName).trim();
      final String resolvedSchoolName =
          schoolName.isNotEmpty ? schoolName : payload.schoolName;

      final String rawCat =
          ((data['licenseCategory'] as String?) ?? payload.licenseCategory.code)
              .trim()
              .toUpperCase();
      final LicenseCategory category = LicenseCategory.values.firstWhere(
        (LicenseCategory c) => c.code == rawCat,
        orElse: () => payload.licenseCategory,
      );

      final String? expiresAtIso = data['expiresAtIso'] as String?;
      final DateTime? proExpiresAt =
          expiresAtIso != null ? DateTime.tryParse(expiresAtIso) : null;
      final int? serverDurationDays = (data['durationDays'] as num?)?.toInt();
      final int durationDays = serverDurationDays != null &&
              serverDurationDays > 0
          ? serverDurationDays
          : (proExpiresAt != null
              ? proExpiresAt.difference(DateTime.now()).inDays.clamp(1, 1095)
              : payload.durationDays);

      final OskSchoolMetadata baseMeta =
          OskVoucherService.resolveSchoolMetadata(resolvedSchoolId);
      final OskSchoolMetadata resolvedMeta = OskSchoolMetadata(
        schoolId: resolvedSchoolId,
        schoolName: resolvedSchoolName,
        city: baseMeta.city,
        badgeText: baseMeta.badgeText,
        accentColorHex: payload.schoolBranding?.accentColorHex ??
            baseMeta.accentColorHex,
      );

      final OskVoucherPayload resolvedPayload = OskVoucherPayload(
        normalizedCode: payload.normalizedCode,
        schoolId: resolvedSchoolId,
        schoolName: resolvedSchoolName,
        licenseCategory: category,
        durationDays: durationDays,
        expiresAt: proExpiresAt ?? payload.expiresAt,
        unlockedFeatures: payload.unlockedFeatures,
        schoolMetadata: resolvedMeta,
        schoolBranding: payload.schoolBranding,
        isShortFormat: payload.isShortFormat,
      );

      return OskVoucherRemoteRedeemResult(
        payload: resolvedPayload,
        proExpiresAt: proExpiresAt,
      );
    } on OskVoucherCloudException {
      rethrow;
    } on FirebaseFunctionsException catch (error) {
      final OskVoucherValidationResult mapped = mapFirebaseFunctionsError(
        error.code,
        serverMessage: error.message,
      );
      throw OskVoucherCloudException(
        status: mapped.status,
        messagePl: mapped.errorMessagePl ??
            'Nie udało się aktywować kodu OSK na serwerze.',
      );
    } on TimeoutException {
      throw const OskVoucherCloudException(
        status: OskVoucherValidationStatus.networkError,
        messagePl:
            'Przekroczono czas oczekiwania na serwer. Sprawdź połączenie z internetem.',
      );
    } catch (_) {
      throw const OskVoucherCloudException(
        status: OskVoucherValidationStatus.networkError,
        messagePl:
            'Brak połączenia z serwerem. Aktywacja kodu OSK wymaga dostępu do internetu.',
      );
    }
  }

  @override
  Future<OskIssueVoucherBatchResult> issueVoucherBatch({
    required String schoolId,
    required int count,
    LicenseCategory category = LicenseCategory.b,
    int durationDays = 90,
    int expiresInDays = 365,
    String? batchLabel,
  }) async {
    final String cleanSchoolId = schoolId.trim();
    if (cleanSchoolId.isEmpty) {
      throw const OskVoucherCloudException(
        status: OskVoucherValidationStatus.invalidFormat,
        messagePl: 'Wymagany identyfikator szkoły OSK.',
      );
    }
    if (callOverride == null && !FirebaseBootstrap.isAvailable) {
      throw const OskVoucherCloudException(
        status: OskVoucherValidationStatus.networkError,
        messagePl:
            'Usługa chmurowa Firebase jest niedostępna. Sprawdź połączenie z internetem.',
      );
    }

    final Map<String, dynamic> requestParams = <String, dynamic>{
      'schoolId': cleanSchoolId,
      'count': count,
      'licenseCategory': category.code,
      'durationDays': durationDays,
      'expiresInDays': expiresInDays,
      if (batchLabel != null && batchLabel.trim().isNotEmpty)
        'batchLabel': batchLabel.trim(),
    };

    try {
      final Map<String, dynamic> data;
      if (callOverride != null) {
        data = await callOverride!('issueOskVoucherBatch', requestParams)
            .timeout(timeout);
      } else {
        final HttpsCallable callable =
            (_functions ?? FirebaseFunctions.instance)
                .httpsCallable('issueOskVoucherBatch');
        final HttpsCallableResult<dynamic> result =
            await callable.call<dynamic>(requestParams).timeout(timeout);
        final Object? rawData = result.data;
        if (rawData is Map) {
          data = rawData.map<String, dynamic>(
            (Object? key, Object? value) =>
                MapEntry<String, dynamic>(key.toString(), value),
          );
        } else {
          data = <String, dynamic>{};
        }
      }

      return parseIssueBatchResponse(
        data,
        fallbackSchoolId: cleanSchoolId,
        fallbackCategory: category,
        fallbackDurationDays: durationDays,
      );
    } on OskVoucherCloudException {
      rethrow;
    } on FirebaseFunctionsException catch (error) {
      final String trimmedServer = error.message?.trim() ?? '';
      final OskVoucherValidationStatus status = switch (error.code.trim().toLowerCase()) {
        'unauthenticated' || 'permission-denied' =>
          OskVoucherValidationStatus.unauthenticated,
        'invalid-argument' => OskVoucherValidationStatus.invalidFormat,
        'not-found' => OskVoucherValidationStatus.notFound,
        'failed-precondition' => OskVoucherValidationStatus.expired,
        _ => OskVoucherValidationStatus.networkError,
      };
      throw OskVoucherCloudException(
        status: status,
        messagePl: trimmedServer.isNotEmpty
            ? trimmedServer
            : 'Nie udało się wygenerować paczki kodów OSK na serwerze.',
      );
    } on TimeoutException {
      throw const OskVoucherCloudException(
        status: OskVoucherValidationStatus.networkError,
        messagePl:
            'Przekroczono czas oczekiwania na serwer. Sprawdź połączenie z internetem.',
      );
    } catch (_) {
      throw const OskVoucherCloudException(
        status: OskVoucherValidationStatus.networkError,
        messagePl:
            'Brak połączenia z serwerem. Generowanie kodów OSK wymaga dostępu do internetu.',
      );
    }
  }

  @override
  Future<bool> registerRedemption({
    required OskVoucherPayload payload,
    required String studentFullName,
    String? pkkNumber,
    required DateTime redeemedAt,
  }) async {
    await redeemVoucherOnServer(
      payload: payload,
      studentFullName: studentFullName,
      pkkNumber: pkkNumber,
    );
    return true;
  }
}

/// Zegar systemowy wstrzykiwalny w testach.
typedef OskVoucherClock = DateTime Function();

/// Silnik generowania, kryptograficznej walidacji offline/online i aktywacji Voucherów OSK.
class OskVoucherService extends ChangeNotifier {
  static const String keyActiveVoucherJson = 'osk_active_voucher_record_v1';
  static const String keyRedeemedCodes = 'osk_redeemed_voucher_codes_v1';
  static const String keyOskPartnerCode = 'osk_partner_code';

  /// Bezpieczny alfabet Base32 (bez niejednoznacznych znaków `0/O`, `1/I`).
  static const String checksumAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  /// Obsługiwane okresy ważności voucherów OSK (dni).
  static const List<int> supportedDurations = <int>[30, 90, 180, 365];

  static final Map<String, OskSchoolMetadata> _knownSchools =
      <String, OskSchoolMetadata>{
    'AUTOSTART': const OskSchoolMetadata(
      schoolId: 'AUTOSTART',
      schoolName: 'OSK Auto-Start',
      city: 'Warszawa',
      badgeText: 'AS',
      accentColorHex: 0xFF2563EB,
    ),
    'EXPERT': const OskSchoolMetadata(
      schoolId: 'EXPERT',
      schoolName: 'OSK Expert',
      city: 'Kraków',
      badgeText: 'EX',
      accentColorHex: 0xFF0EA5E9,
    ),
    'MOTOPL': const OskSchoolMetadata(
      schoolId: 'MOTOPL',
      schoolName: 'OSK Moto-PL',
      city: 'Wrocław',
      badgeText: 'MP',
      accentColorHex: 0xFF10B981,
    ),
    'MASTER': const OskSchoolMetadata(
      schoolId: 'MASTER',
      schoolName: 'OSK Master Drive',
      city: 'Poznań',
      badgeText: 'MD',
      accentColorHex: 0xFF8B5CF6,
    ),
    'RONDO': const OskSchoolMetadata(
      schoolId: 'RONDO',
      schoolName: 'OSK Rondo',
      city: 'Gdańsk',
      badgeText: 'RN',
      accentColorHex: 0xFFF59E0B,
    ),
  };

  static const String _formatDomainTag = 'OSK-DEMO-OFFLINE-FORMAT-V2';
  static final math.Random _secureRandom = math.Random.secure();

  static String _computeFormatTag(String input, {required int length}) {
    final List<int> digest =
        sha256.convert(utf8.encode('$_formatDomainTag:$input')).bytes;
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < length; i++) {
      final int idx = digest[i] % checksumAlphabet.length;
      buffer.write(checksumAlphabet[idx]);
    }
    return buffer.toString();
  }

  static final RegExp _fullFormatRegex = RegExp(
    r'^OSK-([A-Z0-9]{2,16})-([BACDT])(30|90|180|365)-([A-Z0-9]{4}|[A-Z0-9]{8})$',
  );
  static final RegExp _shortFormatRegex = RegExp(
    r'^OSK-(\d{4})-([A-Z0-9]{4})$',
  );

  static final OskVoucherService instance = OskVoucherService._internal();

  OskVoucherService._internal();

  SharedPreferences? _prefs;
  OskVoucherCloudAdapter? _customCloudAdapter;
  OskVoucherClock _clock = DateTime.now;

  OskActiveVoucherRecord? _activeVoucher;
  Set<String> _redeemedCodes = <String>{};

  OskVoucherCloudAdapter get _cloudAdapter {
    final OskVoucherCloudAdapter? custom = _customCloudAdapter;
    if (custom != null) return custom;
    return FirebaseFunctionsOskVoucherCloudAdapter();
  }

  OskActiveVoucherRecord? get activeVoucher => _activeVoucher;
  Set<String> get redeemedCodes => Set<String>.unmodifiable(_redeemedCodes);

  /// Resetuje wstrzyknięty w testach adapter chmurowy do domyślnego wyboru.
  @visibleForTesting
  void resetCloudAdapterForTesting() {
    _customCloudAdapter = null;
  }

  /// Konfiguruje zależności (wstrzykiwane w `main.dart` lub testach).
  void configure({
    SharedPreferences? prefs,
    OskVoucherCloudAdapter? cloudAdapter,
    OskVoucherClock? clock,
  }) {
    if (cloudAdapter != null) {
      _customCloudAdapter = cloudAdapter;
    }
    if (clock != null) {
      _clock = clock;
    }
    if (prefs != null) {
      loadFromPrefs(prefs);
    }
  }

  /// Wczytuje stan aktywnego vouchera i wykorzystanych kodów z [prefs].
  void loadFromPrefs(SharedPreferences prefs) {
    _prefs = prefs;
    final List<String> redeemedList =
        prefs.getStringList(keyRedeemedCodes) ?? const <String>[];
    _redeemedCodes = redeemedList.map((String e) => e.toUpperCase()).toSet();

    final String? rawRecord = prefs.getString(keyActiveVoucherJson);
    if (rawRecord != null && rawRecord.isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(rawRecord);
        if (decoded is Map<String, dynamic>) {
          _activeVoucher = OskActiveVoucherRecord.fromJson(decoded);
        }
      } catch (_) {
        _activeVoucher = null;
      }
    } else {
      _activeVoucher = null;
    }
    notifyListeners();
  }

  Future<SharedPreferences?> _resolvePrefs() async {
    if (_prefs != null) return _prefs;
    try {
      _prefs = await SharedPreferences.getInstance();
      loadFromPrefs(_prefs!);
      return _prefs;
    } catch (_) {
      return null;
    }
  }

  /// Normalizuje i formatuje wpisywany kod wielkimi literami z myślnikami.
  static String formatVoucherInput(String raw) {
    final String cleaned =
        raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9-]'), '');
    return cleaned.replaceAll(RegExp(r'-{2,}'), '-');
  }

  /// Sprawdza poprawność opcjonalnego numeru PKK (20 cyfr po usunięciu spacji/myślników).
  static bool isValidOptionalPkk(String? rawPkk) {
    if (rawPkk == null || rawPkk.trim().isEmpty) return true;
    final String digitsOnly = rawPkk.replaceAll(RegExp(r'[\s-]'), '');
    return RegExp(r'^\d{20}$').hasMatch(digitsOnly);
  }

  /// Normalizuje numer PKK do 20 cyfr lub `null`, jeśli pusty.
  static String? normalizePkk(String? rawPkk) {
    if (rawPkk == null || rawPkk.trim().isEmpty) return null;
    return rawPkk.replaceAll(RegExp(r'[\s-]'), '');
  }

  /// Generuje kryptograficznie podpisany kod OSK w pełnym formacie:
  /// `OSK-<KOD_SZKOŁY>-<KATEGORIA><WAŻNOŚĆ>-<SUMA_KONTROLNA>`.
  static String generateVoucherCode({
    required String schoolId,
    LicenseCategory category = LicenseCategory.b,
    int durationDays = 90,
  }) {
    final String cleanSchool =
        schoolId.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (cleanSchool.length < 2 || cleanSchool.length > 16) {
      throw ArgumentError.value(
        schoolId,
        'schoolId',
        'Kod szkoły musi mieć 2..16 znaków alfanumerycznych.',
      );
    }
    if (!supportedDurations.contains(durationDays)) {
      throw ArgumentError.value(
        durationDays,
        'durationDays',
        'Obsługiwane okresy to 30, 90, 180 lub 365 dni.',
      );
    }
    final String body = 'OSK-$cleanSchool-${category.code}$durationDays';
    final String checksum = _computeFormatTag(body, length: 4);
    return '$body-$checksum';
  }

  /// Generuje paczkę jednorazowych kodów OSK po stronie serwera przez Cloud Function `issueOskVoucherBatch`.
  Future<OskIssueVoucherBatchResult> issueVoucherBatch({
    required String schoolId,
    required int count,
    LicenseCategory category = LicenseCategory.b,
    int durationDays = 90,
    int expiresInDays = 365,
    String? batchLabel,
  }) {
    return _cloudAdapter.issueVoucherBatch(
      schoolId: schoolId,
      count: count,
      category: category,
      durationDays: durationDays,
      expiresInDays: expiresInDays,
      batchLabel: batchLabel,
    );
  }

  /// Generuje unikalny, lokalnie formatowany kod OSK z kryptograficznie losowym nonce (`math.Random.secure()`).
  static String generateBatchVoucherCode({
    required String schoolId,
    required int sequenceIndex,
    LicenseCategory category = LicenseCategory.b,
    int durationDays = 90,
    int? salt,
  }) {
    final String cleanSchool =
        schoolId.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (cleanSchool.length < 2 || cleanSchool.length > 16) {
      throw ArgumentError.value(
        schoolId,
        'schoolId',
        'Kod szkoły musi mieć 2..16 znaków alfanumerycznych.',
      );
    }
    if (!supportedDurations.contains(durationDays)) {
      throw ArgumentError.value(
        durationDays,
        'durationDays',
        'Obsługiwane okresy to 30, 90, 180 lub 365 dni.',
      );
    }
    final int effectiveSalt = salt ?? _secureRandom.nextInt(0x7FFFFFFF);
    final String nonce = _encodeNonce4(sequenceIndex, effectiveSalt);
    final String body = 'OSK-$cleanSchool-${category.code}$durationDays-$nonce';
    final String checksum = _computeFormatTag(body, length: 4);
    return '$body$checksum';
  }

  static String _encodeNonce4(int sequenceIndex, int salt) {
    final int mixed = ((sequenceIndex * 2654435761) ^ salt).abs();
    const int len = checksumAlphabet.length;
    final int d0 = sequenceIndex.abs() % len;
    final int d1 = (sequenceIndex.abs() ~/ len) % len;
    final int d2 = mixed % len;
    final int d3 = (mixed ~/ len) % len;
    return '${checksumAlphabet[d1]}${checksumAlphabet[d0]}${checksumAlphabet[d2]}${checksumAlphabet[d3]}';
  }

  /// Generuje kryptograficznie podpisany kod OSK z osadzonym własnym
  /// brandingiem szkoły jazdy (`OSK-<KOD>-<KAT><DNI>-<HMAC>~<TOKEN>`).
  static String generateBrandedVoucherCode({
    required OskSchoolBrandingModel branding,
    LicenseCategory category = LicenseCategory.b,
    int durationDays = 90,
  }) {
    final String base = generateVoucherCode(
      schoolId: branding.schoolId,
      category: category,
      durationDays: durationDays,
    );
    final String token = branding.encodeVoucherMetadataToken();
    return '$base~$token';
  }

  /// Generuje krótki kod OSK w formacie `OSK-<ROK>-<XXXX>`.
  static String generateShortVoucherCode({
    int? year,
    LicenseCategory category = LicenseCategory.b,
    int durationDays = 90,
  }) {
    final int resolvedYear = year ?? DateTime.now().year;
    final int durIndex = supportedDurations.indexOf(durationDays);
    if (durIndex < 0) {
      throw ArgumentError.value(
        durationDays,
        'durationDays',
        'Obsługiwane okresy to 30, 90, 180 lub 365 dni.',
      );
    }
    final int packedMeta = category.index * 4 + durIndex;
    final String metaChar = checksumAlphabet[packedMeta];
    final String checksum3 = _computeFormatTag(
      'OSK-$resolvedYear-$metaChar',
      length: 3,
    );
    return 'OSK-$resolvedYear-$metaChar$checksum3';
  }

  static OskSchoolMetadata resolveSchoolMetadata(String schoolId) {
    final String upper = schoolId.toUpperCase();
    final OskSchoolBrandingModel? custom =
        OskSchoolBrandingRegistry.instance.customBrandings[upper];
    if (custom != null) {
      return OskSchoolMetadata(
        schoolId: custom.schoolId,
        schoolName: custom.schoolName,
        city: custom.city,
        badgeText: custom.effectiveInitials,
        accentColorHex: custom.accentColorHex,
      );
    }
    final OskSchoolMetadata? known = _knownSchools[upper];
    if (known != null) return known;
    final String badge = upper.length >= 2 ? upper.substring(0, 2) : upper;
    return OskSchoolMetadata(
      schoolId: upper,
      schoolName: 'OSK $upper',
      badgeText: badge,
    );
  }

  /// Weryfikuje kod offline (format, suma kontrolna HMAC, ważność, duplikaty).
  OskVoucherValidationResult validateCodeOffline(String rawCode) {
    final String trimmedRaw = rawCode.trim();
    OskSchoolBrandingModel? embeddedBranding;
    String codePart = trimmedRaw;
    if (trimmedRaw.contains('~')) {
      final int tildeIdx = trimmedRaw.indexOf('~');
      codePart = trimmedRaw.substring(0, tildeIdx);
      final String tokenPart = trimmedRaw.substring(tildeIdx + 1);
      embeddedBranding =
          OskSchoolBrandingModel.tryDecodeVoucherMetadataToken(tokenPart);
    }

    final String normalized = formatVoucherInput(codePart).trim();
    if (normalized.isEmpty) {
      return const OskVoucherValidationResult(
        status: OskVoucherValidationStatus.invalidFormat,
        errorMessagePl: 'Wpisz kod aktywacyjny otrzymany ze szkoły jazdy OSK.',
      );
    }

    if (_redeemedCodes.contains(normalized)) {
      return const OskVoucherValidationResult(
        status: OskVoucherValidationStatus.alreadyRedeemed,
        errorMessagePl: 'Ten kod OSK został już aktywowany na tym urządzeniu.',
      );
    }

    final Match? fullMatch = _fullFormatRegex.firstMatch(normalized);
    if (fullMatch != null) {
      final String schoolId = fullMatch.group(1)!;
      final String catCode = fullMatch.group(2)!;
      final int durationDays = int.parse(fullMatch.group(3)!);
      final String providedTag = fullMatch.group(4)!;

      final String body;
      final String providedChecksum;
      if (providedTag.length == 8) {
        final String nonce = providedTag.substring(0, 4);
        providedChecksum = providedTag.substring(4);
        body = 'OSK-$schoolId-$catCode$durationDays-$nonce';
      } else {
        providedChecksum = providedTag;
        body = 'OSK-$schoolId-$catCode$durationDays';
      }
      final String expectedChecksum = _computeFormatTag(body, length: 4);
      if (providedChecksum != expectedChecksum) {
        return const OskVoucherValidationResult(
          status: OskVoucherValidationStatus.invalidChecksum,
          errorMessagePl:
              'Nieprawidłowa suma kontrolna kodu OSK. Sprawdź literówki.',
        );
      }

      final LicenseCategory category = LicenseCategory.values.firstWhere(
        (LicenseCategory c) => c.code == catCode,
        orElse: () => LicenseCategory.b,
      );
      final OskSchoolBrandingModel? resolvedBranding = embeddedBranding ??
          OskSchoolBrandingRegistry.instance.resolveBranding(
            schoolId: schoolId,
          );
      final OskSchoolMetadata schoolMeta = embeddedBranding != null
          ? OskSchoolMetadata(
              schoolId: embeddedBranding.schoolId,
              schoolName: embeddedBranding.schoolName,
              city: embeddedBranding.city,
              badgeText: embeddedBranding.effectiveInitials,
              accentColorHex: embeddedBranding.accentColorHex,
            )
          : resolveSchoolMetadata(schoolId);

      return OskVoucherValidationResult(
        status: OskVoucherValidationStatus.valid,
        payload: OskVoucherPayload(
          normalizedCode: normalized,
          schoolId: schoolId,
          schoolName: schoolMeta.schoolName,
          licenseCategory: category,
          durationDays: durationDays,
          schoolMetadata: schoolMeta,
          schoolBranding: resolvedBranding,
          isShortFormat: false,
        ),
      );
    }

    final Match? shortMatch = _shortFormatRegex.firstMatch(normalized);
    if (shortMatch != null) {
      final int year = int.parse(shortMatch.group(1)!);
      final String tag = shortMatch.group(2)!;
      final String metaChar = tag[0];
      final String providedChecksum3 = tag.substring(1);

      final String expectedChecksum3 = _computeFormatTag(
        'OSK-$year-$metaChar',
        length: 3,
      );
      if (providedChecksum3 != expectedChecksum3) {
        return const OskVoucherValidationResult(
          status: OskVoucherValidationStatus.invalidChecksum,
          errorMessagePl:
              'Nieprawidłowa suma kontrolna krótkiego kodu OSK.',
        );
      }

      final int packedMeta = checksumAlphabet.indexOf(metaChar);
      final int catIndex = packedMeta ~/ 4;
      final int durIndex = packedMeta % 4;
      if (packedMeta < 0 ||
          catIndex >= LicenseCategory.values.length ||
          durIndex >= supportedDurations.length) {
        return const OskVoucherValidationResult(
          status: OskVoucherValidationStatus.invalidFormat,
          errorMessagePl: 'Nierozpoznane parametry kategorii w kodzie OSK.',
        );
      }

      final int currentYear = _clock().year;
      if (year < currentYear) {
        return OskVoucherValidationResult(
          status: OskVoucherValidationStatus.expired,
          errorMessagePl:
              'Ten kod OSK z rocznika $year wygasł. Poproś szkołę o aktualny kod.',
        );
      }

      final OskSchoolMetadata schoolMeta = resolveSchoolMetadata('$year');
      return OskVoucherValidationResult(
        status: OskVoucherValidationStatus.valid,
        payload: OskVoucherPayload(
          normalizedCode: normalized,
          schoolId: schoolMeta.schoolId,
          schoolName: schoolMeta.schoolName,
          licenseCategory: LicenseCategory.values[catIndex],
          durationDays: supportedDurations[durIndex],
          expiresAt: DateTime(year, 12, 31, 23, 59, 59),
          schoolMetadata: schoolMeta,
          isShortFormat: true,
        ),
      );
    }

    return const OskVoucherValidationResult(
      status: OskVoucherValidationStatus.invalidFormat,
      errorMessagePl:
          'Nieprawidłowy format kodu. Użyj np. OSK-AUTOSTART-B90-7K4M.',
    );
  }

  /// Weryfikuje kod lokalnie (podgląd/demo), a opcjonalnie także przez adapter chmurowy.
  Future<OskVoucherValidationResult> validateCode(
    String rawCode, {
    bool tryCloud = true,
  }) async {
    await _resolvePrefs();
    final OskVoucherValidationResult offlineResult = validateCodeOffline(rawCode);
    if (!offlineResult.isValid || !tryCloud) {
      return offlineResult;
    }
    try {
      final OskVoucherValidationResult? cloudResult = await _cloudAdapter
          .verifyVoucherOnline(offlineResult.payload!.normalizedCode);
      if (cloudResult != null) {
        return cloudResult;
      }
    } on OskVoucherCloudException catch (error) {
      return OskVoucherValidationResult(
        status: error.status,
        errorMessagePl: error.messagePl,
        verifiedOnline: error.status != OskVoucherValidationStatus.networkError,
      );
    } catch (_) {
      // Brak internetu nie blokuje lokalnego podglądu offline/demo.
    }
    return offlineResult;
  }

  OskVoucherPayload _buildPreliminaryServerPayload(String rawCode) {
    final String trimmedRaw = rawCode.trim();
    OskSchoolBrandingModel? embeddedBranding;
    String codePart = trimmedRaw;
    if (trimmedRaw.contains('~')) {
      final int tildeIdx = trimmedRaw.indexOf('~');
      codePart = trimmedRaw.substring(0, tildeIdx);
      embeddedBranding = OskSchoolBrandingModel.tryDecodeVoucherMetadataToken(
        trimmedRaw.substring(tildeIdx + 1),
      );
    }
    final String normalized = formatVoucherInput(codePart).trim();
    final Match? fullMatch = _fullFormatRegex.firstMatch(normalized);
    if (fullMatch != null) {
      final String schoolId = fullMatch.group(1)!;
      final String catCode = fullMatch.group(2)!;
      final int durationDays = int.parse(fullMatch.group(3)!);
      final LicenseCategory category = LicenseCategory.values.firstWhere(
        (LicenseCategory c) => c.code == catCode,
        orElse: () => LicenseCategory.b,
      );
      final OskSchoolMetadata meta = resolveSchoolMetadata(schoolId);
      return OskVoucherPayload(
        normalizedCode: normalized,
        schoolId: schoolId,
        schoolName: embeddedBranding?.schoolName ?? meta.schoolName,
        licenseCategory: category,
        durationDays: durationDays,
        schoolMetadata: meta,
        schoolBranding: embeddedBranding,
      );
    }
    return OskVoucherPayload(
      normalizedCode: normalized,
      schoolId: 'OSK',
      schoolName: embeddedBranding?.schoolName ?? 'Szkoła Jazdy OSK',
      licenseCategory: LicenseCategory.b,
      durationDays: 90,
      schoolMetadata: const OskSchoolMetadata(
        schoolId: 'OSK',
        schoolName: 'Szkoła Jazdy OSK',
      ),
      schoolBranding: embeddedBranding,
    );
  }

  /// Aktywuje zweryfikowany Voucher OSK:
  /// - zapisuje imię, nazwisko i opcjonalny numer PKK,
  /// - przełącza kategorię prawa jazdy na tę z kodu,
  /// - odblokowuje dostęp PRO na `durationDays` dni,
  /// - przypina kursanta do szkoły jazdy w `OskCourseRepository` i `SharedPreferences`.
  Future<OskVoucherRedemptionResult> redeemVoucher({
    required String rawCode,
    required String studentFullName,
    String? pkkNumber,
    AppSettingsNotifier? settingsNotifier,
    SubscriptionService? subscriptionService,
    OskCourseRepository? courseRepository,
    bool tryCloud = true,
  }) async {
    final String trimmedName = studentFullName.trim();
    if (trimmedName.length < 3) {
      return const OskVoucherRedemptionResult(
        success: false,
        validation: OskVoucherValidationResult(
          status: OskVoucherValidationStatus.invalidFormat,
          errorMessagePl: 'Podaj pełne imię i nazwisko kursanta.',
        ),
        errorMessagePl: 'Podaj pełne imię i nazwisko kursanta (min. 3 znaki).',
      );
    }

    if (!isValidOptionalPkk(pkkNumber)) {
      return const OskVoucherRedemptionResult(
        success: false,
        validation: OskVoucherValidationResult(
          status: OskVoucherValidationStatus.invalidFormat,
          errorMessagePl: 'Numer PKK musi składać się z 20 cyfr.',
        ),
        errorMessagePl:
            'Numer PKK jest nieprawidłowy — pozostaw pusty lub wpisz dokładnie 20 cyfr.',
      );
    }

    await _resolvePrefs();
    final String? normalizedPkk = normalizePkk(pkkNumber);
    final OskVoucherCloudAdapter activeAdapter = _cloudAdapter;

    late OskVoucherValidationResult validation;
    late OskVoucherPayload payload;
    DateTime? serverProExpiresAt;

    if (tryCloud && activeAdapter is FirebaseFunctionsOskVoucherCloudAdapter) {
      final OskVoucherPayload preliminary =
          _buildPreliminaryServerPayload(rawCode);
      if (preliminary.normalizedCode.length < 8) {
        const OskVoucherValidationResult badFormat = OskVoucherValidationResult(
          status: OskVoucherValidationStatus.invalidFormat,
          errorMessagePl: 'Wpisz poprawny kod aktywacyjny ze szkoły jazdy OSK.',
        );
        return const OskVoucherRedemptionResult(
          success: false,
          validation: badFormat,
          errorMessagePl: 'Wpisz poprawny kod aktywacyjny ze szkoły jazdy OSK.',
        );
      }
      if (_redeemedCodes.contains(preliminary.normalizedCode)) {
        const OskVoucherValidationResult alreadyLocal =
            OskVoucherValidationResult(
          status: OskVoucherValidationStatus.alreadyRedeemed,
          errorMessagePl:
              'Ten kod OSK został już aktywowany na tym urządzeniu.',
        );
        return const OskVoucherRedemptionResult(
          success: false,
          validation: alreadyLocal,
          errorMessagePl:
              'Ten kod OSK został już aktywowany na tym urządzeniu.',
        );
      }
      try {
        final OskVoucherRemoteRedeemResult remoteResult =
            await activeAdapter.redeemVoucherOnServer(
          payload: preliminary,
          studentFullName: trimmedName,
          pkkNumber: normalizedPkk,
        );
        payload = remoteResult.payload;
        serverProExpiresAt = remoteResult.proExpiresAt;
        validation = OskVoucherValidationResult(
          status: OskVoucherValidationStatus.valid,
          payload: payload,
          verifiedOnline: true,
        );
      } on OskVoucherCloudException catch (error) {
        final OskVoucherValidationResult failedValidation =
            OskVoucherValidationResult(
          status: error.status,
          errorMessagePl: error.messagePl,
          verifiedOnline: error.status != OskVoucherValidationStatus.networkError,
        );
        return OskVoucherRedemptionResult(
          success: false,
          validation: failedValidation,
          errorMessagePl: error.messagePl,
        );
      }
    } else {
      validation = await validateCode(rawCode, tryCloud: tryCloud);
      if (!validation.isValid) {
        return OskVoucherRedemptionResult(
          success: false,
          validation: validation,
          errorMessagePl: validation.errorMessagePl,
        );
      }
      payload = validation.payload!;

      if (tryCloud) {
        try {
          final bool accepted = await activeAdapter.registerRedemption(
            payload: payload,
            studentFullName: trimmedName,
            pkkNumber: normalizedPkk,
            redeemedAt: _clock(),
          );
          if (!accepted) {
            const OskVoucherValidationResult rejected =
                OskVoucherValidationResult(
              status: OskVoucherValidationStatus.alreadyRedeemed,
              errorMessagePl:
                  'Ten kod OSK został już wykorzystany lub odrzucony przez serwer.',
              verifiedOnline: true,
            );
            return const OskVoucherRedemptionResult(
              success: false,
              validation: rejected,
              errorMessagePl:
                  'Ten kod OSK został już wykorzystany lub odrzucony przez serwer.',
            );
          }
        } on OskVoucherCloudException catch (error) {
          final OskVoucherValidationResult failed = OskVoucherValidationResult(
            status: error.status,
            errorMessagePl: error.messagePl,
            verifiedOnline:
                error.status != OskVoucherValidationStatus.networkError,
          );
          return OskVoucherRedemptionResult(
            success: false,
            validation: failed,
            errorMessagePl: error.messagePl,
          );
        } catch (_) {
          const OskVoucherValidationResult networkFailure =
              OskVoucherValidationResult(
            status: OskVoucherValidationStatus.networkError,
            errorMessagePl:
                'Brak połączenia z serwerem podczas aktywacji kodu OSK.',
          );
          return const OskVoucherRedemptionResult(
            success: false,
            validation: networkFailure,
            errorMessagePl:
                'Brak połączenia z serwerem podczas aktywacji kodu OSK.',
          );
        }
      }
    }

    final DateTime now = _clock();
    final SubscriptionService subService =
        subscriptionService ?? SubscriptionService.instance;
    final DateTime computedExpiresAt = await subService
        .activateOskVoucherEntitlement(
      durationDays: payload.durationDays,
      schoolName: payload.schoolName,
      now: now,
    );
    final DateTime proExpiresAt = serverProExpiresAt ?? computedExpiresAt;

    if (settingsNotifier != null) {
      await settingsNotifier.setLicenseCategory(payload.licenseCategory);
      await settingsNotifier.setUserJourneyMode(
        AppUserJourneyMode.oskSchoolStudent,
      );
    } else {
      final prefs = await _resolvePrefs();
      await prefs?.setInt('license_category', payload.licenseCategory.index);
      await prefs?.setString(
        AppSettingsKeys.userJourneyMode,
        AppUserJourneyMode.oskSchoolStudent.name,
      );
    }

    final OskCourseRepository repo =
        courseRepository ?? OskCourseRepository.instance;
    await repo.ensureInitialized(prefs: _prefs);
    await repo.updateStudentProfile(
      studentFullName: trimmedName,
      pkkNumber: normalizedPkk,
      oskSchoolName: payload.schoolName,
      oskAccessCode: payload.normalizedCode,
    );

    final OskActiveVoucherRecord record = OskActiveVoucherRecord(
      payload: payload,
      studentFullName: trimmedName,
      pkkNumber: normalizedPkk,
      redeemedAt: now,
      proExpiresAt: proExpiresAt,
    );

    _activeVoucher = record;
    _redeemedCodes = <String>{..._redeemedCodes, payload.normalizedCode};

    final prefs = await _resolvePrefs();
    if (payload.schoolBranding != null) {
      await OskSchoolBrandingRegistry.instance.saveCustomBranding(
        payload.schoolBranding!,
        prefs: prefs,
      );
    }
    if (prefs != null) {
      await prefs.setString(keyActiveVoucherJson, jsonEncode(record.toJson()));
      await prefs.setStringList(keyRedeemedCodes, _redeemedCodes.toList());
      await prefs.setString(keyOskPartnerCode, payload.schoolName);
    }

    notifyListeners();
    return OskVoucherRedemptionResult(
      success: true,
      validation: validation,
      record: record,
    );
  }
}

/// Formatter wpisu kodu OSK: automatyczne wielkie litery oraz myślniki.
class OskVoucherCodeTextInputFormatter extends TextInputFormatter {
  const OskVoucherCodeTextInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String formatted = OskVoucherService.formatVoucherInput(newValue.text);
    final int offset = formatted.length;
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}

/// Provider Riverpod wystawiający stan aktywnego vouchera OSK.
final oskVoucherServiceProvider = Provider<OskVoucherService>((Ref ref) {
  final SharedPreferences? prefs = ref.watch(sharedPreferencesProvider);
  final OskVoucherService service = OskVoucherService.instance;
  if (prefs != null) {
    service.loadFromPrefs(prefs);
  }
  return service;
});
