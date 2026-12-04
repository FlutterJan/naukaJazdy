import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Wynik serwerowej weryfikacji 4-cyfrowego PIN-u stanowiska Kiosk / egzaminu wewnętrznego.
@immutable
class OskSchoolPinVerificationResult {
  final bool isValid;
  final bool pinNotConfigured;
  final bool isLocked;
  final int? remainingAttempts;
  final int? retryAfterSeconds;
  final String? errorMessagePl;

  const OskSchoolPinVerificationResult({
    required this.isValid,
    this.pinNotConfigured = false,
    this.isLocked = false,
    this.remainingAttempts,
    this.retryAfterSeconds,
    this.errorMessagePl,
  });
}

/// Żądanie konfiguracji nowej szkoły OSK w kreatorze właściciela.
@immutable
class OskSchoolOnboardingRequest {
  final String schoolName;
  final String nip;
  final String registryNumber;
  final String city;
  final String address;
  final String phone;
  final String email;
  final String leadInstructorName;
  final String googleMapsReviewUrl;
  final int accentColorHex;
  final String kioskPin;
  final Uint8List? logoBytes;
  final String? logoContentType;

  const OskSchoolOnboardingRequest({
    required this.schoolName,
    required this.nip,
    required this.registryNumber,
    required this.city,
    required this.address,
    this.phone = '',
    this.email = '',
    this.leadInstructorName = '',
    this.googleMapsReviewUrl = '',
    this.accentColorHex = 0xFF2563EB,
    required this.kioskPin,
    this.logoBytes,
    this.logoContentType,
  });
}

/// Wynik rejestracji właściciela i utworzenia szkoły OSK przez Cloud Function `registerOskSchoolOwner`.
@immutable
class OskSchoolOnboardingResult {
  final bool success;
  final String? schoolId;
  final String? schoolCode;
  final String? schoolName;
  final String? logoUrl;
  final String? errorMessagePl;

  const OskSchoolOnboardingResult({
    required this.success,
    this.schoolId,
    this.schoolCode,
    this.schoolName,
    this.logoUrl,
    this.errorMessagePl,
  });
}

/// Sygnatura funkcji weryfikującej PIN szkoły OSK.
typedef OskSchoolPinVerifier = Future<OskSchoolPinVerificationResult> Function({
  required String schoolId,
  required String pin,
});

/// Abstrakcyjna bramka chmurowa dla onboardingu właściciela OSK,
/// uploadu logo do Firebase Storage oraz weryfikacji PIN-u Kiosku.
abstract interface class OskSchoolCloudGateway {
  Future<OskSchoolPinVerificationResult> verifySchoolPin({
    required String schoolId,
    required String pin,
  });

  Future<OskSchoolOnboardingResult> registerOskSchoolOwner(
    OskSchoolOnboardingRequest request,
  );

  Future<String?> uploadSchoolLogo({
    required String schoolId,
    required Uint8List bytes,
    String contentType = 'image/png',
  });
}

/// Produkcyjna implementacja [OskSchoolCloudGateway] komunikująca się z
/// Cloud Functions (`registerOskSchoolOwner`, `verifySchoolPin`),
/// Firebase Storage (`schools/{schoolId}/branding/logo.png`) i Firestore.
class FirebaseOskSchoolCloudGateway implements OskSchoolCloudGateway {
  static const int maxLogoSizeBytes = 2 * 1024 * 1024;
  static const List<int> _nipWeights = <int>[6, 5, 7, 2, 3, 4, 5, 6, 7];

  final FirebaseFunctions? _functions;
  final FirebaseFirestore? _firestore;
  final FirebaseAuth? _auth;
  final http.Client? _httpClient;
  final Duration timeout;

  @visibleForTesting
  final Future<Map<String, dynamic>> Function(
    String functionName,
    Map<String, dynamic> parameters,
  )? callOverride;

  @visibleForTesting
  final Future<String?> Function({
    required String schoolId,
    required Uint8List bytes,
    required String contentType,
  })? logoUploadOverride;

  FirebaseOskSchoolCloudGateway({
    FirebaseFunctions? functions,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 15),
    @visibleForTesting this.callOverride,
    @visibleForTesting this.logoUploadOverride,
  })  : _functions = functions,
        _firestore = firestore,
        _auth = auth,
        _httpClient = httpClient;

  /// Waliduje polski numer NIP (10 cyfr oraz suma kontrolna zgodnie z backendem).
  static bool isValidPolishNip(String rawNip) {
    final String normalized = rawNip.replaceAll(RegExp(r'[\s-]+'), '').trim();
    if (!RegExp(r'^\d{10}$').hasMatch(normalized) ||
        RegExp(r'^0{10}$').hasMatch(normalized)) {
      return false;
    }
    int sum = 0;
    for (int i = 0; i < 9; i++) {
      sum += int.parse(normalized[i]) * _nipWeights[i];
    }
    final int expected = sum % 11;
    final int actual = int.parse(normalized[9]);
    return expected != 10 && expected == actual;
  }

  /// Normalizuje polski numer NIP do samych 10 cyfr.
  static String normalizeNip(String rawNip) =>
      rawNip.replaceAll(RegExp(r'[\s-]+'), '').trim();

  /// Sprawdza, czy podany ciąg jest poprawnym 4-cyfrowym PIN-em.
  static bool isValidFourDigitPin(String pin) =>
      RegExp(r'^\d{4}$').hasMatch(pin.trim());

  Future<Map<String, dynamic>> _callFunction(
    String name,
    Map<String, dynamic> params,
  ) async {
    if (callOverride != null) {
      return callOverride!(name, params).timeout(timeout);
    }
    final HttpsCallable callable =
        (_functions ?? FirebaseFunctions.instance).httpsCallable(name);
    final HttpsCallableResult<dynamic> result =
        await callable.call<dynamic>(params).timeout(timeout);
    final Object? rawData = result.data;
    if (rawData is Map) {
      return rawData.map<String, dynamic>(
        (Object? key, Object? value) =>
            MapEntry<String, dynamic>(key.toString(), value),
      );
    }
    return const <String, dynamic>{};
  }

  @override
  Future<OskSchoolPinVerificationResult> verifySchoolPin({
    required String schoolId,
    required String pin,
  }) async {
    final String cleanSchoolId = schoolId.trim();
    final String cleanPin = pin.trim();

    if (!isValidFourDigitPin(cleanPin)) {
      return const OskSchoolPinVerificationResult(
        isValid: false,
        errorMessagePl: 'PIN instruktora musi składać się z dokładnie 4 cyfr.',
      );
    }

    if (cleanSchoolId.isEmpty) {
      return const OskSchoolPinVerificationResult(
        isValid: false,
        pinNotConfigured: true,
        errorMessagePl:
            'PIN szkoły nie został jeszcze ustawiony lub brak przypisanej szkoły OSK. '
            'Właściciel musi skonfigurować szkołę i 4-cyfrowy PIN Kiosku w Panelu OSK.',
      );
    }

    if (callOverride == null && !FirebaseBootstrap.isAvailable) {
      return const OskSchoolPinVerificationResult(
        isValid: false,
        pinNotConfigured: true,
        errorMessagePl:
            'Weryfikacja PIN wymaga połączenia z Firebase. '
            'Jeśli PIN szkoły nie został jeszcze ustawiony, skonfiguruj go w Panelu OSK.',
      );
    }

    try {
      final Map<String, dynamic> data = await _callFunction(
        'verifySchoolPin',
        <String, dynamic>{
          'schoolId': cleanSchoolId,
          'pin': cleanPin,
        },
      );

      final bool valid = (data['valid'] as bool?) ?? false;
      if (valid) {
        return const OskSchoolPinVerificationResult(isValid: true);
      }

      final bool locked = (data['locked'] as bool?) ?? false;
      final int? remaining = (data['remainingAttempts'] as num?)?.toInt();
      final int? retryAfter = (data['retryAfterSeconds'] as num?)?.toInt();

      final String message;
      if (locked) {
        final int minutes = retryAfter != null ? (retryAfter / 60).ceil() : 15;
        message =
            'Zbyt wiele błędnych prób PIN. Stanowisko zablokowane na $minutes min.';
      } else if (remaining != null) {
        message =
            'Nieprawidłowy PIN instruktora. Pozostało prób: $remaining.';
      } else {
        message = 'Nieprawidłowy Kod / PIN Instruktora.';
      }

      return OskSchoolPinVerificationResult(
        isValid: false,
        isLocked: locked,
        remainingAttempts: remaining,
        retryAfterSeconds: retryAfter,
        errorMessagePl: message,
      );
    } on FirebaseFunctionsException catch (error) {
      return mapPinVerificationException(error);
    } on TimeoutException {
      return const OskSchoolPinVerificationResult(
        isValid: false,
        errorMessagePl:
            'Przekroczono czas połączenia podczas weryfikacji PIN-u. Spróbuj ponownie.',
      );
    } catch (error) {
      AppLogger.instance.error(
        'OskSchoolCloudGateway',
        'Błąd weryfikacji PIN szkoły $cleanSchoolId: $error',
      );
      return const OskSchoolPinVerificationResult(
        isValid: false,
        errorMessagePl:
            'Nie udało się zweryfikować PIN-u szkoły na serwerze. Spróbuj ponownie.',
      );
    }
  }

  /// Mapuje błędy Cloud Function `verifySchoolPin` na komunikaty PL.
  @visibleForTesting
  static OskSchoolPinVerificationResult mapPinVerificationException(
    FirebaseFunctionsException error,
  ) {
    final String code = error.code.trim().toLowerCase();
    final String serverMsg = error.message?.trim() ?? '';
    return switch (code) {
      'failed-precondition' => const OskSchoolPinVerificationResult(
          isValid: false,
          pinNotConfigured: true,
          errorMessagePl:
              'PIN szkoły nie został jeszcze ustawiony. '
              'Właściciel OSK musi ustawić własny 4-cyfrowy PIN Kiosku w Panelu OSK.',
        ),
      'resource-exhausted' => OskSchoolPinVerificationResult(
          isValid: false,
          isLocked: true,
          errorMessagePl: serverMsg.isNotEmpty
              ? serverMsg
              : 'Zbyt wiele błędnych prób PIN. Odczekaj 15 minut.',
        ),
      'permission-denied' => const OskSchoolPinVerificationResult(
          isValid: false,
          errorMessagePl:
              'Brak aktywnego członkostwa w tej szkole OSK do weryfikacji PIN-u.',
        ),
      'unauthenticated' => const OskSchoolPinVerificationResult(
          isValid: false,
          errorMessagePl:
              'Zaloguj się w aplikacji przed weryfikacją PIN-u szkoły OSK.',
        ),
      'invalid-argument' => OskSchoolPinVerificationResult(
          isValid: false,
          errorMessagePl: serverMsg.isNotEmpty
              ? serverMsg
              : 'PIN instruktora musi składać się z dokładnie 4 cyfr.',
        ),
      'unavailable' || 'deadline-exceeded' => const OskSchoolPinVerificationResult(
          isValid: false,
          errorMessagePl:
              'Brak połączenia z serwerem Firebase. Sprawdź internet i spróbuj ponownie.',
        ),
      _ => OskSchoolPinVerificationResult(
          isValid: false,
          errorMessagePl: serverMsg.isNotEmpty
              ? serverMsg
              : 'Nie udało się zweryfikować PIN-u szkoły ($code).',
        ),
    };
  }

  @override
  Future<OskSchoolOnboardingResult> registerOskSchoolOwner(
    OskSchoolOnboardingRequest request,
  ) async {
    final String cleanName = request.schoolName.trim();
    final String cleanNip = normalizeNip(request.nip);
    final String cleanRegistry = request.registryNumber.trim();
    final String cleanCity = request.city.trim();
    final String cleanAddress = request.address.trim();
    final String cleanPin = request.kioskPin.trim();

    if (cleanName.length < 2) {
      return const OskSchoolOnboardingResult(
        success: false,
        errorMessagePl: 'Nazwa szkoły OSK musi zawierać co najmniej 2 znaki.',
      );
    }
    if (!isValidPolishNip(cleanNip)) {
      return const OskSchoolOnboardingResult(
        success: false,
        errorMessagePl:
            'Podaj poprawny 10-cyfrowy numer NIP (z prawidłową sumą kontrolną).',
      );
    }
    if (cleanRegistry.length < 2) {
      return const OskSchoolOnboardingResult(
        success: false,
        errorMessagePl: 'Numer ewidencyjny OSK ze Starostwa jest wymagany.',
      );
    }
    if (cleanCity.length < 2) {
      return const OskSchoolOnboardingResult(
        success: false,
        errorMessagePl: 'Miasto siedziby OSK jest wymagane.',
      );
    }
    if (cleanAddress.length < 3) {
      return const OskSchoolOnboardingResult(
        success: false,
        errorMessagePl: 'Adres siedziby OSK jest wymagany.',
      );
    }
    if (!isValidFourDigitPin(cleanPin)) {
      return const OskSchoolOnboardingResult(
        success: false,
        errorMessagePl:
            'Obowiązkowy PIN Kiosku musi składać się z dokładnie 4 cyfr.',
      );
    }
    if (request.logoBytes != null &&
        request.logoBytes!.length > maxLogoSizeBytes) {
      return const OskSchoolOnboardingResult(
        success: false,
        errorMessagePl: 'Plik logo może mieć maksymalnie 2 MB.',
      );
    }

    if (callOverride == null && !FirebaseBootstrap.isAvailable) {
      return const OskSchoolOnboardingResult(
        success: false,
        errorMessagePl:
            'Rejestracja szkoły OSK wymaga połączenia z Firebase.',
      );
    }

    try {
      final Map<String, dynamic> payload = <String, dynamic>{
        'schoolName': cleanName,
        'nip': cleanNip,
        'registryNumber': cleanRegistry,
        'city': cleanCity,
        'address': cleanAddress,
        'phone': request.phone.trim(),
        if (request.email.trim().isNotEmpty) 'email': request.email.trim(),
        if (request.leadInstructorName.trim().isNotEmpty)
          'leadInstructorName': request.leadInstructorName.trim(),
        if (request.googleMapsReviewUrl.trim().isNotEmpty)
          'googleMapsReviewUrl': request.googleMapsReviewUrl.trim(),
        'accentColorHex': request.accentColorHex,
        'kioskPin': cleanPin,
      };

      final Map<String, dynamic> response = await _callFunction(
        'registerOskSchoolOwner',
        payload,
      );

      final String schoolId = (response['schoolId'] as String?)?.trim() ?? '';
      final String schoolCode =
          (response['schoolCode'] as String?)?.trim() ?? schoolId;
      final String returnedName =
          (response['schoolName'] as String?)?.trim() ?? cleanName;

      if (schoolId.isEmpty) {
        return const OskSchoolOnboardingResult(
          success: false,
          errorMessagePl:
              'Serwer nie zwrócił identyfikatora nowo utworzonej szkoły OSK.',
        );
      }

      String? uploadedLogoUrl;
      if (request.logoBytes != null && request.logoBytes!.isNotEmpty) {
        uploadedLogoUrl = await uploadSchoolLogo(
          schoolId: schoolId,
          bytes: request.logoBytes!,
          contentType: request.logoContentType ?? 'image/png',
        );
        if (uploadedLogoUrl != null && uploadedLogoUrl.isNotEmpty) {
          await _updatePublicBrandingLogoUrl(
            schoolId: schoolId,
            logoUrl: uploadedLogoUrl,
          );
        }
      }

      final OskSchoolBrandingModel brandingModel = OskSchoolBrandingModel(
        schoolId: schoolId,
        schoolCode: schoolCode,
        schoolName: returnedName,
        city: cleanCity,
        oskRegistryNumber: cleanRegistry,
        phoneNumber: request.phone.trim(),
        email: request.email.trim(),
        address: cleanAddress,
        leadInstructorName: request.leadInstructorName.trim(),
        accentColorHex: request.accentColorHex,
        logoUrl: uploadedLogoUrl,
        googleMapsReviewUrl: request.googleMapsReviewUrl.trim(),
      );
      final SharedPreferences? prefs = await _tryGetPrefs();
      await OskSchoolBrandingRegistry.instance.saveCustomBranding(
        brandingModel,
        prefs: prefs,
      );

      return OskSchoolOnboardingResult(
        success: true,
        schoolId: schoolId,
        schoolCode: schoolCode,
        schoolName: returnedName,
        logoUrl: uploadedLogoUrl,
      );
    } on FirebaseFunctionsException catch (error) {
      return OskSchoolOnboardingResult(
        success: false,
        errorMessagePl: error.message?.trim().isNotEmpty == true
            ? error.message!.trim()
            : 'Błąd rejestracji szkoły OSK (${error.code}).',
      );
    } on TimeoutException {
      return const OskSchoolOnboardingResult(
        success: false,
        errorMessagePl:
            'Przekroczono czas rejestracji szkoły OSK. Sprawdź internet i spróbuj ponownie.',
      );
    } catch (error) {
      return OskSchoolOnboardingResult(
        success: false,
        errorMessagePl: 'Nie udało się zapisać szkoły OSK: $error',
      );
    }
  }

  @override
  Future<String?> uploadSchoolLogo({
    required String schoolId,
    required Uint8List bytes,
    String contentType = 'image/png',
  }) async {
    final String cleanSchoolId = schoolId.trim();
    if (cleanSchoolId.isEmpty ||
        bytes.isEmpty ||
        bytes.length > maxLogoSizeBytes) {
      return null;
    }
    if (logoUploadOverride != null) {
      return logoUploadOverride!(
        schoolId: cleanSchoolId,
        bytes: bytes,
        contentType: contentType,
      );
    }

    if (!FirebaseBootstrap.isAvailable) {
      return null;
    }

    final String bucket =
        (Firebase.app().options.storageBucket ?? '').trim();
    if (bucket.isEmpty) {
      AppLogger.instance.error(
        'OskSchoolCloudGateway',
        'Brak skonfigurowanego storageBucket w FirebaseOptions.',
      );
      return null;
    }

    final FirebaseAuth? auth = _auth ?? FirebaseBootstrap.authOrNull;
    final String? idToken = await auth?.currentUser?.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      AppLogger.instance.error(
        'OskSchoolCloudGateway',
        'Brak tokenu Firebase Auth do wysłania logo OSK.',
      );
      return null;
    }

    final String objectPath = 'schools/$cleanSchoolId/branding/logo.png';
    final String encodedObject = Uri.encodeComponent(objectPath);
    final Uri uploadUri = Uri.parse(
      'https://firebasestorage.googleapis.com/v0/b/$bucket/o'
      '?uploadType=media&name=$encodedObject',
    );

    final http.Client client = _httpClient ?? http.Client();
    final bool ownsClient = _httpClient == null;
    try {
      final http.Response response = await client
          .post(
            uploadUri,
            headers: <String, String>{
              'Authorization': 'Firebase $idToken',
              'Content-Type':
                  contentType.startsWith('image/') ? contentType : 'image/png',
            },
            body: bytes,
          )
          .timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        AppLogger.instance.error(
          'OskSchoolCloudGateway',
          'Błąd uploadu logo do Firebase Storage (${response.statusCode}): ${response.body}',
        );
        return null;
      }

      final Object? decoded = jsonDecode(response.body);
      String? downloadToken;
      if (decoded is Map) {
        final String? rawTokens = decoded['downloadTokens']?.toString();
        if (rawTokens != null && rawTokens.trim().isNotEmpty) {
          downloadToken = rawTokens.split(',').first.trim();
        }
      }
      final String baseUrl =
          'https://firebasestorage.googleapis.com/v0/b/$bucket/o/$encodedObject?alt=media';
      return downloadToken != null && downloadToken.isNotEmpty
          ? '$baseUrl&token=$downloadToken'
          : baseUrl;
    } finally {
      if (ownsClient) {
        client.close();
      }
    }
  }

  Future<void> _updatePublicBrandingLogoUrl({
    required String schoolId,
    required String logoUrl,
  }) async {
    final FirebaseFirestore? firestore =
        _firestore ?? FirebaseBootstrap.firestoreOrNull;
    if (firestore == null) return;
    try {
      await firestore
          .collection('schools')
          .doc(schoolId)
          .collection('public')
          .doc('branding')
          .set(
            <String, Object?>{
              'logoUrl': logoUrl,
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          )
          .timeout(timeout);
    } catch (error) {
      AppLogger.instance.error(
        'OskSchoolCloudGateway',
        'Nie udało się zaktualizować logoUrl w schools/$schoolId/public/branding: $error',
      );
    }
  }

  Future<SharedPreferences?> _tryGetPrefs() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }
}

/// Globalny punkt dostępu do bramki chmurowej szkoły OSK.
abstract final class OskSchoolCloudService {
  static final FirebaseOskSchoolCloudGateway instance =
      FirebaseOskSchoolCloudGateway();
}

/// Provider Riverpod wystawiający bramkę chmurową szkoły OSK.
final Provider<OskSchoolCloudGateway> oskSchoolCloudGatewayProvider =
    Provider<OskSchoolCloudGateway>((Ref ref) {
  return OskSchoolCloudService.instance;
});
