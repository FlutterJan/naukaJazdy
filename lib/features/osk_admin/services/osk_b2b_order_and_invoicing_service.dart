import 'dart:async';
import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/services/platform_legal_config_service.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_voucher_print_sheet_generator.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Obsługiwane metody płatności B2B dla OSK (wyłącznie przelew bankowy IBAN,
/// BLIK na telefon oraz bezpłatny pakiet startowy — bez Stripe/bramek kartowych).
enum OskB2bPaymentMethod {
  bankTransfer('bank_transfer', 'Przelew bankowy (IBAN)'),
  blikPhone('blik_phone', 'BLIK na telefon'),
  freeTrial('free_trial', 'Pakiet testowy 0,00 zł');

  final String cloudValue;
  final String labelPl;

  const OskB2bPaymentMethod(this.cloudValue, this.labelPl);

  static OskB2bPaymentMethod fromCloudValue(String? raw) {
    return switch (raw?.trim()) {
      'blik_phone' => OskB2bPaymentMethod.blikPhone,
      'free_trial' => OskB2bPaymentMethod.freeTrial,
      _ => OskB2bPaymentMethod.bankTransfer,
    };
  }
}

/// Błąd realizacji zamówienia B2B po stronie klienta lub Cloud Function `createB2bOrder`.
class OskB2bOrderException implements Exception {
  final String code;
  final String message;

  const OskB2bOrderException(this.message, {this.code = 'unknown'});

  @override
  String toString() => message;
}

/// Odpowiedź Cloud Function `createB2bOrder` (`b2b_orders/{orderId}`).
@immutable
class OskB2bCloudOrderResponse {
  final String orderId;
  final String status;
  final String? schoolId;
  final String planId;
  final int vouchersQuantity;
  final int amountNetGrosze;
  final int amountGrossGrosze;
  final String currency;
  final String paymentMethod;
  final String paymentReference;
  final String iban;
  final String blikPhone;

  const OskB2bCloudOrderResponse({
    required this.orderId,
    required this.status,
    this.schoolId,
    required this.planId,
    required this.vouchersQuantity,
    required this.amountNetGrosze,
    required this.amountGrossGrosze,
    this.currency = 'PLN',
    required this.paymentMethod,
    required this.paymentReference,
    this.iban = '',
    this.blikPhone = '',
  });

  factory OskB2bCloudOrderResponse.fromMap(Map<String, dynamic> map) {
    return OskB2bCloudOrderResponse(
      orderId: (map['orderId'] as String? ?? '').trim(),
      status: (map['status'] as String? ?? 'pending_transfer').trim(),
      schoolId: (map['schoolId'] as String?)?.trim(),
      planId: (map['planId'] as String? ?? '').trim(),
      vouchersQuantity: (map['vouchersQuantity'] as num?)?.toInt() ?? 0,
      amountNetGrosze: (map['amountNetGrosze'] as num?)?.toInt() ?? 0,
      amountGrossGrosze: (map['amountGrossGrosze'] as num?)?.toInt() ?? 0,
      currency: (map['currency'] as String? ?? 'PLN').trim(),
      paymentMethod:
          (map['paymentMethod'] as String? ?? 'bank_transfer').trim(),
      paymentReference: (map['paymentReference'] as String? ?? '').trim(),
      iban: (map['iban'] as String? ?? '').trim(),
      blikPhone: (map['blikPhone'] as String? ?? '').trim(),
    );
  }
}

/// Kontrakt chmurowy tworzenia zamówienia B2B i emisji startowej puli kodów.
abstract interface class OskB2bOrderCloudGateway {
  Future<OskB2bCloudOrderResponse> createB2bOrder(Map<String, dynamic> params);

  Future<List<OskAdminVoucherRecord>> issueStarterVouchers({
    required String schoolId,
    required int count,
    required LicenseCategory category,
    required int durationDays,
    required String groupName,
  });
}

/// Produkcyjny adapter Cloud Functions v2 (`createB2bOrder` + `issueOskVoucherBatch`).
class FirebaseFunctionsB2bOrderGateway implements OskB2bOrderCloudGateway {
  final FirebaseFunctions? _functions;
  final OskVoucherService? _voucherService;
  final Future<Map<String, dynamic>> Function(
    String functionName,
    Map<String, dynamic> params,
  )? callOverride;
  final Duration timeout;

  const FirebaseFunctionsB2bOrderGateway({
    FirebaseFunctions? functions,
    OskVoucherService? voucherService,
    this.callOverride,
    this.timeout = const Duration(seconds: 20),
  })  : _functions = functions,
        _voucherService = voucherService;

  @override
  Future<OskB2bCloudOrderResponse> createB2bOrder(
    Map<String, dynamic> params,
  ) async {
    try {
      final Map<String, dynamic> data;
      if (callOverride != null) {
        data = await callOverride!('createB2bOrder', params).timeout(timeout);
      } else {
        if (!FirebaseBootstrap.isAvailable) {
          throw const OskB2bOrderException(
            'Usługa chmurowa Firebase jest niedostępna. Sprawdź połączenie z internetem.',
            code: 'unavailable',
          );
        }
        final HttpsCallable callable =
            (_functions ?? FirebaseFunctions.instance)
                .httpsCallable('createB2bOrder');
        final HttpsCallableResult<dynamic> result =
            await callable.call<dynamic>(params).timeout(timeout);
        final Object? raw = result.data;
        if (raw is Map) {
          data = raw.map<String, dynamic>(
            (Object? key, Object? value) =>
                MapEntry<String, dynamic>(key.toString(), value),
          );
        } else {
          data = <String, dynamic>{};
        }
      }

      final OskB2bCloudOrderResponse parsed =
          OskB2bCloudOrderResponse.fromMap(data);
      if (parsed.orderId.isEmpty) {
        throw const OskB2bOrderException(
          'Serwer nie zwrócił identyfikatora zamówienia B2B.',
          code: 'internal',
        );
      }
      return parsed;
    } on OskB2bOrderException {
      rethrow;
    } on FirebaseFunctionsException catch (error) {
      final String serverMsg = error.message?.trim() ?? '';
      throw OskB2bOrderException(
        serverMsg.isNotEmpty
            ? serverMsg
            : 'Nie udało się zapisać zamówienia B2B (${error.code}).',
        code: error.code,
      );
    } on TimeoutException {
      throw const OskB2bOrderException(
        'Przekroczono czas oczekiwania na serwer zamówień B2B.',
        code: 'deadline-exceeded',
      );
    } catch (error) {
      throw OskB2bOrderException(
        'Błąd połączenia podczas składania zamówienia B2B: $error',
        code: 'network-error',
      );
    }
  }

  @override
  Future<List<OskAdminVoucherRecord>> issueStarterVouchers({
    required String schoolId,
    required int count,
    required LicenseCategory category,
    required int durationDays,
    required String groupName,
  }) async {
    final OskVoucherService service =
        _voucherService ?? OskVoucherService.instance;
    final OskIssueVoucherBatchResult result = await service.issueVoucherBatch(
      schoolId: schoolId,
      count: count,
      category: category,
      durationDays: durationDays,
      batchLabel: groupName,
    );
    final DateTime now = DateTime.now();
    return result.codes
        .map(
          (OskIssuedVoucherItem item) => OskAdminVoucherRecord(
            code: item.code,
            category: item.licenseCategory.code,
            durationDays: item.durationDays,
            groupName: groupName,
            status: OskAdminVoucherStatus.free,
            createdAt: now,
          ),
        )
        .toList(growable: false);
  }
}

/// Dostępne plany B2B dla Ośrodków Szkolenia Kierowców (OSK).
enum OskB2bPlanType {
  starterTrial10,
  pack30,
  pack100,
  unlimitedSubscription,
}

/// Pełna specyfikacja planu B2B z ceną netto/VAT/brutto oraz pulą kodów.
@immutable
class OskB2bPlanSpec {
  final OskB2bPlanType type;
  final String id;
  final String title;
  final String shortTitle;
  final String subtitle;
  final int voucherCount;
  final int durationDays;
  final int grossPriceGrosze;
  final int vatRatePercent;
  final String priceLabel;
  final String perStudentLabel;
  final bool isSubscription;
  final bool isFreeTrial;
  final String? badgeLabel;
  final List<String> highlights;

  const OskB2bPlanSpec({
    required this.type,
    required this.id,
    required this.title,
    required this.shortTitle,
    required this.subtitle,
    required this.voucherCount,
    required this.durationDays,
    required this.grossPriceGrosze,
    this.vatRatePercent = 23,
    required this.priceLabel,
    required this.perStudentLabel,
    this.isSubscription = false,
    this.isFreeTrial = false,
    this.badgeLabel,
    required this.highlights,
  });

  /// Kwota netto w groszach wyliczona z kwoty brutto i stawki VAT.
  int get netPriceGrosze {
    if (grossPriceGrosze == 0) return 0;
    return (grossPriceGrosze * 100 / (100 + vatRatePercent)).round();
  }

  /// Kwota podatku VAT w groszach (`brutto - netto`).
  int get vatAmountGrosze => grossPriceGrosze - netPriceGrosze;

  String get formattedNetPln => formatPlnFromGrosze(netPriceGrosze);
  String get formattedVatPln => formatPlnFromGrosze(vatAmountGrosze);
  String get formattedGrossPln => formatPlnFromGrosze(grossPriceGrosze);

  static String formatPlnFromGrosze(int grosze) {
    final int zl = grosze ~/ 100;
    final int gr = (grosze % 100).abs();
    return '$zl,${gr.toString().padLeft(2, '0')} zł';
  }
}

/// Dane formularza zamówienia B2B składanego przez właściciela OSK.
@immutable
class OskB2bOrderRequest {
  final String schoolName;
  final String nip;
  final String address;
  final String oskRegistryNumber;
  final String email;
  final String phone;
  final OskB2bPlanType planType;
  final bool acceptedB2bTerms;
  final bool acceptedRodoDpa;
  final LicenseCategory category;
  final int accentColorHex;
  final OskB2bPaymentMethod paymentMethod;

  const OskB2bOrderRequest({
    required this.schoolName,
    required this.nip,
    required this.address,
    required this.oskRegistryNumber,
    required this.email,
    required this.phone,
    required this.planType,
    required this.acceptedB2bTerms,
    required this.acceptedRodoDpa,
    this.category = LicenseCategory.b,
    this.accentColorHex = 0xFF2563EB,
    this.paymentMethod = OskB2bPaymentMethod.bankTransfer,
  });

  String get normalizedNip =>
      OskB2bOrderAndInvoicingService.normalizeNip(nip);

  OskB2bPaymentMethod get effectivePaymentMethod =>
      planType == OskB2bPlanType.starterTrial10
          ? OskB2bPaymentMethod.freeTrial
          : (paymentMethod == OskB2bPaymentMethod.freeTrial
              ? OskB2bPaymentMethod.bankTransfer
              : paymentMethod);

  Map<String, Object?> toJson() => <String, Object?>{
        'schoolName': schoolName.trim(),
        'nip': normalizedNip,
        'address': address.trim(),
        'oskRegistryNumber': oskRegistryNumber.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'planType': planType.name,
        'paymentMethod': effectivePaymentMethod.cloudValue,
        'acceptedB2bTerms': acceptedB2bTerms,
        'acceptedRodoDpa': acceptedRodoDpa,
        'category': category.code,
        'accentColorHex': accentColorHex,
      };
}

/// Wynik walidacji formularza zamówienia B2B.
@immutable
class OskB2bOrderValidationResult {
  final Map<String, String> fieldErrors;

  const OskB2bOrderValidationResult(this.fieldErrors);

  bool get isValid => fieldErrors.isEmpty;

  String? errorFor(String field) => fieldErrors[field];
}

/// Wygenerowany dokument rozliczeniowy (Faktura Proforma / Rachunek B2B).
@immutable
class OskB2bInvoiceDocument {
  final String documentNumber;
  final String documentTitle;
  final DateTime issuedAt;
  final DateTime paymentDueAt;
  final String sellerName;
  final String sellerNip;
  final String sellerAddress;
  final String buyerName;
  final String buyerNip;
  final String buyerAddress;
  final String buyerOskRegistryNumber;
  final String buyerEmail;
  final String itemDescription;
  final int quantity;
  final int netAmountGrosze;
  final int vatRatePercent;
  final int vatAmountGrosze;
  final int grossAmountGrosze;
  final bool isPaidZeroOrder;
  final String printableHtml;
  final String paymentMethod;
  final String paymentReference;
  final String iban;
  final String blikPhone;
  final String vatExemptionNote;
  final String supportEmail;
  final String orderStatus;

  const OskB2bInvoiceDocument({
    required this.documentNumber,
    required this.documentTitle,
    required this.issuedAt,
    required this.paymentDueAt,
    required this.sellerName,
    required this.sellerNip,
    required this.sellerAddress,
    required this.buyerName,
    required this.buyerNip,
    required this.buyerAddress,
    required this.buyerOskRegistryNumber,
    required this.buyerEmail,
    required this.itemDescription,
    required this.quantity,
    required this.netAmountGrosze,
    required this.vatRatePercent,
    required this.vatAmountGrosze,
    required this.grossAmountGrosze,
    required this.isPaidZeroOrder,
    required this.printableHtml,
    this.paymentMethod = 'bank_transfer',
    this.paymentReference = '',
    this.iban = '',
    this.blikPhone = '',
    this.vatExemptionNote = '',
    this.supportEmail = '',
    this.orderStatus = 'paid',
  });

  String get formattedNet =>
      OskB2bPlanSpec.formatPlnFromGrosze(netAmountGrosze);
  String get formattedVat =>
      OskB2bPlanSpec.formatPlnFromGrosze(vatAmountGrosze);
  String get formattedGross =>
      OskB2bPlanSpec.formatPlnFromGrosze(grossAmountGrosze);
}

/// Wygenerowana i elektronicznie podpisana Umowa Powierzenia Danych Osobowych (RODO art. 28).
@immutable
class OskRodoDpaDocument {
  final String agreementNumber;
  final DateTime signedAt;
  final String controllerName;
  final String controllerNip;
  final String controllerAddress;
  final String controllerOskRegistryNumber;
  final String controllerEmail;
  final String processorName;
  final String signatureSha256;
  final String plainText;
  final String printableHtml;

  const OskRodoDpaDocument({
    required this.agreementNumber,
    required this.signedAt,
    required this.controllerName,
    required this.controllerNip,
    required this.controllerAddress,
    required this.controllerOskRegistryNumber,
    required this.controllerEmail,
    required this.processorName,
    required this.signatureSha256,
    required this.plainText,
    required this.printableHtml,
  });
}

/// Kompletny wynik realizacji samoobsługowego zamówienia B2B dla OSK.
@immutable
class OskB2bOrderResult {
  final String orderId;
  final DateTime createdAt;
  final OskB2bOrderRequest request;
  final OskB2bPlanSpec plan;
  final OskSchoolBrandingModel schoolBranding;
  final List<OskAdminVoucherRecord> generatedVouchers;
  final String voucherPrintSheetHtml;
  final OskB2bInvoiceDocument invoiceDocument;
  final OskRodoDpaDocument rodoDpaDocument;
  final String orderStatus;
  final OskB2bPaymentMethod paymentMethod;
  final String paymentReference;
  final String iban;
  final String blikPhone;

  const OskB2bOrderResult({
    required this.orderId,
    required this.createdAt,
    required this.request,
    required this.plan,
    required this.schoolBranding,
    required this.generatedVouchers,
    required this.voucherPrintSheetHtml,
    required this.invoiceDocument,
    required this.rodoDpaDocument,
    this.orderStatus = 'paid',
    this.paymentMethod = OskB2bPaymentMethod.bankTransfer,
    this.paymentReference = '',
    this.iban = '',
    this.blikPhone = '',
  });

  bool get isPaid => orderStatus == 'paid';
  bool get isPendingTransfer => orderStatus == 'pending_transfer';
}

/// Samoobsługowy silnik zamówień B2B, walidacji polskiego NIP,
/// generowania dokumentów rozliczeniowych (Proforma/Rachunek z przelewem IBAN/BLIK),
/// Umowy Powierzenia RODO art. 28 oraz realizacji zamówień przez `createB2bOrder`.
class OskB2bOrderAndInvoicingService {
  static const String keyOrdersHistoryJson = 'osk_b2b_orders_history_v1';

  /// Mapuje [OskB2bPlanType] na identyfikator planu w Cloud Function `createB2bOrder`.
  static String cloudPlanIdForType(OskB2bPlanType type) => switch (type) {
        OskB2bPlanType.starterTrial10 => 'starter_trial_10',
        OskB2bPlanType.pack30 => 'starter',
        OskB2bPlanType.pack100 => 'pro',
        OskB2bPlanType.unlimitedSubscription => 'enterprise',
      };

  static const List<OskB2bPlanSpec> availablePlans = <OskB2bPlanSpec>[
    OskB2bPlanSpec(
      type: OskB2bPlanType.starterTrial10,
      id: 'starter_trial_10',
      title: 'Pakiet Startowy Testowy (10 kodów PRO na 90 dni)',
      shortTitle: 'Startowy 10 kodów',
      subtitle: '10 kodów PRO na 90 dni — 0,00 zł dla nowego OSK',
      voucherCount: 10,
      durationDays: 90,
      grossPriceGrosze: 0,
      priceLabel: '0,00 zł',
      perStudentLabel: '0,00 zł / kursant',
      isFreeTrial: true,
      badgeLabel: 'BEZPŁATNY START',
      highlights: <String>[
        'Natychmiastowe wydanie 10 prawdziwych kodów OSK-... (90 dni)',
        'Gotowy arkusz A4 z kodami QR do wydruku w biurze OSK',
        'Automatyczny Co-Branding szkoły w aplikacji kursantów',
      ],
    ),
    OskB2bPlanSpec(
      type: OskB2bPlanType.pack30,
      id: 'pack_30_pro',
      title: 'Pakiet 30 Kodów Kursanta PRO (90 dni)',
      shortTitle: 'Pakiet 30 kodów',
      subtitle: '30 kodów PRO na 90 dni + Panel Instruktorów',
      voucherCount: 30,
      durationDays: 90,
      grossPriceGrosze: 29700,
      priceLabel: '297,00 zł',
      perStudentLabel: '9,90 zł / kursant',
      badgeLabel: 'POPULARNY',
      highlights: <String>[
        '30 pełnych dostępów PRO + E-Wykłady 30h na 90 dni',
        'Faktura Proforma / Rachunek B2B w koszty OSK',
        'Protokoły Egzaminu Wewnętrznego A4 zgodne ze Starostwem',
      ],
    ),
    OskB2bPlanSpec(
      type: OskB2bPlanType.pack100,
      id: 'pack_100_pro',
      title: 'Pakiet 100 Kodów Kursanta PRO (90 dni)',
      shortTitle: 'Pakiet 100 kodów',
      subtitle: '100 kodów PRO na 90 dni + pełny White-Label OSK',
      voucherCount: 100,
      durationDays: 90,
      grossPriceGrosze: 79000,
      priceLabel: '790,00 zł',
      perStudentLabel: '7,90 zł / kursant',
      badgeLabel: 'NAJLEPSZA CENA',
      highlights: <String>[
        '100 kodów PRO na 90 dni (oszczędność 20% względem pakietu 30)',
        'Pełna Teczka Kontrolna Starostwa + Mapa Błędów Grupy',
        'Priorytetowy Co-Branding na ekranie głównym kursantów',
      ],
    ),
    OskB2bPlanSpec(
      type: OskB2bPlanType.unlimitedSubscription,
      id: 'unlimited_monthly',
      title: 'Abonament Nielimitowany OSK',
      shortTitle: 'Abonament OSK',
      subtitle: 'Do 100 aktywnych kursantów + Panel Instruktorów',
      voucherCount: 100,
      durationDays: 30,
      grossPriceGrosze: 14900,
      priceLabel: '149,00 zł / mies.',
      perStudentLabel: 'od 1,49 zł / kursant',
      isSubscription: true,
      badgeLabel: 'ELASTYCZNY',
      highlights: <String>[
        'Do 100 aktywnych kursantów jednocześnie w Panelu Instruktorów',
        'Stała opłata miesięczna 149,00 zł brutto w koszty firmy',
        'Pełny pakiet dokumentów RODO i ewidencji czasu nauki art. 23',
      ],
    ),
  ];

  static OskB2bPlanSpec specForPlan(OskB2bPlanType type) {
    return availablePlans.firstWhere(
      (OskB2bPlanSpec p) => p.type == type,
      orElse: () => availablePlans.first,
    );
  }

  /// Normalizuje numer NIP usuwając spacje, myślniki i opcjonalny prefiks `PL`.
  static String normalizeNip(String rawNip) {
    String cleaned = rawNip.trim().toUpperCase();
    if (cleaned.startsWith('PL')) {
      cleaned = cleaned.substring(2);
    }
    return cleaned.replaceAll(RegExp(r'[\s\-]'), '');
  }

  /// Weryfikuje polski numer NIP: dokładnie 10 cyfr oraz poprawna suma kontrolna
  /// z wagami `[6, 5, 7, 2, 3, 4, 5, 6, 7]` (modulo 11, wynik 10 jest niedozwolony).
  static bool isValidPolishNip(String rawNip) {
    final String nip = normalizeNip(rawNip);
    if (!RegExp(r'^\d{10}$').hasMatch(nip)) {
      return false;
    }
    if (nip == '0000000000') {
      return false;
    }
    const List<int> weights = <int>[6, 5, 7, 2, 3, 4, 5, 6, 7];
    int sum = 0;
    for (int i = 0; i < 9; i++) {
      sum += int.parse(nip[i]) * weights[i];
    }
    final int checksum = sum % 11;
    if (checksum == 10) {
      return false;
    }
    return checksum == int.parse(nip[9]);
  }

  /// Formatuje poprawny 10-cyfrowy NIP w czytelnej postaci `XXX-XXX-XX-XX`.
  static String formatPolishNip(String rawNip) {
    final String nip = normalizeNip(rawNip);
    if (nip.length != 10) return rawNip.trim();
    return '${nip.substring(0, 3)}-${nip.substring(3, 6)}-'
        '${nip.substring(6, 8)}-${nip.substring(8, 10)}';
  }

  /// Waliduje kompletny formularz zamówienia B2B OSK.
  static OskB2bOrderValidationResult validateRequest(
    OskB2bOrderRequest request,
  ) {
    final Map<String, String> errors = <String, String>{};

    if (request.schoolName.trim().length < 3) {
      errors['schoolName'] =
          'Podaj pełną nazwę firmy / Ośrodka Szkolenia Kierowców (min. 3 znaki).';
    }
    if (!isValidPolishNip(request.nip)) {
      errors['nip'] =
          'Nieprawidłowy polski numer NIP (wymagane 10 cyfr i poprawna suma kontrolna).';
    }
    if (request.address.trim().length < 6) {
      errors['address'] =
          'Podaj pełny adres siedziby OSK (ulica, kod pocztowy, miejscowość).';
    }
    if (request.oskRegistryNumber.trim().length < 4) {
      errors['oskRegistryNumber'] =
          'Podaj numer w rejestrze przedsiębiorców prowadzących OSK (np. 00421464P).';
    }
    final String email = request.email.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      errors['email'] = 'Podaj poprawny adres e-mail biura OSK.';
    }
    final String digitsPhone =
        request.phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsPhone.length < 9) {
      errors['phone'] =
          'Podaj poprawny numer telefonu kontaktowego (min. 9 cyfr).';
    }
    if (!request.acceptedB2bTerms) {
      errors['acceptedB2bTerms'] =
          'Wymagana akceptacja Regulaminu Współpracy B2B dla OSK.';
    }
    if (!request.acceptedRodoDpa) {
      errors['acceptedRodoDpa'] =
          'Wymagana akceptacja Umowy Powierzenia Danych Osobowych (RODO art. 28).';
    }

    return OskB2bOrderValidationResult(errors);
  }

  /// Wylicza identyfikator `schoolId` (2..16 znaków A-Z0-9) z nazwy szkoły.
  static String deriveSchoolId(String schoolName, {String? nip}) {
    final String upper = _stripPolishDiacritics(schoolName.toUpperCase())
        .replaceAll('OSK', ' ')
        .replaceAll('SZKOLA JAZDY', ' ')
        .replaceAll('SZKOŁA JAZDY', ' ');
    final String alnum = upper.replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (alnum.length >= 4) {
      return alnum.length > 12 ? alnum.substring(0, 12) : alnum;
    }
    final String nipDigits =
        normalizeNip(nip ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    final String suffix =
        nipDigits.length >= 4 ? nipDigits.substring(0, 4) : '2026';
    final String combined = '${alnum}OSK$suffix';
    return combined.length > 12 ? combined.substring(0, 12) : combined;
  }

  static String _extractCityFromAddress(String address) {
    final List<String> parts = address
        .split(',')
        .map((String s) => s.trim())
        .where((String s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'Polska';
    final String last = parts.last;
    final String withoutPostal =
        last.replaceAll(RegExp(r'\b\d{2}-\d{3}\b'), '').trim();
    return withoutPostal.isEmpty ? last : withoutPostal;
  }

  /// Realizuje zamówienie B2B:
  /// 1. Waliduje dane i polski NIP oraz pobiera dane prawne z `platform_config/legal_entity`.
  /// 2. Przygotowuje `OskSchoolBrandingModel` i podpisuje SHA-256 Umowę Powierzenia RODO (art. 28).
  /// 3. Wywołuje Cloud Function `createB2bOrder` (`b2b_orders/{orderId}`), zwracając
  ///    dane do ręcznej płatności przelewem bankowym (`iban`) / BLIKiem (`blikPhone`).
  /// 4. Dla pakietu startowego `starter_trial_10` (status `paid`) pobiera realne
  ///    vouchery z serwera (`issueOskVoucherBatch`) i buduje arkusz A4 z QR.
  static Future<OskB2bOrderResult> submitOrder(
    OskB2bOrderRequest request, {
    DateTime? now,
    OskSchoolBrandingRegistry? brandingRegistry,
    SharedPreferences? prefs,
    PlatformLegalEntityConfig? legalConfig,
    OskB2bOrderCloudGateway? cloudGateway,
    String? existingSchoolId,
  }) async {
    final OskB2bOrderValidationResult validation = validateRequest(request);
    if (!validation.isValid) {
      throw ArgumentError(validation.fieldErrors.values.first);
    }

    final DateTime timestamp = now ?? DateTime.now();
    final OskB2bPlanSpec plan = specForPlan(request.planType);
    final String formattedNip = formatPolishNip(request.nip);
    final String derivedSchoolCode = deriveSchoolId(
      request.schoolName,
      nip: request.nip,
    );
    final String city = _extractCityFromAddress(request.address);
    final OskB2bPaymentMethod effectivePaymentMethod =
        request.effectivePaymentMethod;

    final PlatformLegalEntityConfig resolvedLegal = legalConfig ??
        await PlatformLegalConfigService.instance.load(prefs: prefs);

    final String orderSeed =
        '$derivedSchoolCode|$formattedNip|${plan.id}|${timestamp.toIso8601String()}';
    final String shortHash = sha256
        .convert(utf8.encode(orderSeed))
        .toString()
        .substring(0, 6)
        .toUpperCase();
    final String monthStr = timestamp.month.toString().padLeft(2, '0');
    final String localOrderId = 'ZAM-OSK/${timestamp.year}/$monthStr/$shortHash';

    final OskRodoDpaDocument preRodo = buildRodoDpaDocument(
      orderId: localOrderId,
      signedAt: timestamp,
      request: request,
      formattedNip: formattedNip,
      legalConfig: resolvedLegal,
    );

    final bool useCloud = cloudGateway != null || FirebaseBootstrap.isAvailable;
    if (!useCloud && !PlatformEnv.isFlutterTest) {
      throw const OskB2bOrderException(
        'Brak połączenia z Firebase. Składanie zamówień B2B wymaga aktywnego połączenia z internetem.',
        code: 'unavailable',
      );
    }

    String finalOrderId = localOrderId;
    String finalSchoolId = derivedSchoolCode;
    String orderStatus =
        plan.isFreeTrial ? 'paid' : 'pending_transfer';
    String paymentReference = localOrderId;
    String effectiveIban = resolvedLegal.iban;
    String effectiveBlikPhone = resolvedLegal.blikPhone;
    int? serverNetGrosze;
    int? serverGrossGrosze;
    List<OskAdminVoucherRecord> vouchers = <OskAdminVoucherRecord>[];
    final String groupLabel = plan.isFreeTrial
        ? 'Pakiet Startowy (10 kodów)'
        : plan.shortTitle;

    if (useCloud) {
      final OskB2bOrderCloudGateway gateway =
          cloudGateway ?? const FirebaseFunctionsB2bOrderGateway();
      final Map<String, dynamic> params = <String, dynamic>{
        if (existingSchoolId != null && existingSchoolId.trim().isNotEmpty)
          'schoolId': existingSchoolId.trim(),
        'schoolCode': derivedSchoolCode,
        'schoolName': request.schoolName.trim(),
        'nip': request.normalizedNip,
        'registryNumber': request.oskRegistryNumber.trim().toUpperCase(),
        'billingEmail': request.email.trim(),
        'city': city,
        'address': request.address.trim(),
        'phone': request.phone.trim(),
        'accentColorHex': request.accentColorHex,
        'planId': cloudPlanIdForType(plan.type),
        'vouchersQuantity': plan.voucherCount,
        'paymentMethod': effectivePaymentMethod.cloudValue,
        'rodoDocumentSha256': preRodo.signatureSha256.toLowerCase(),
      };

      final OskB2bCloudOrderResponse cloudResp =
          await gateway.createB2bOrder(params);
      finalOrderId = cloudResp.orderId;
      orderStatus = cloudResp.status;
      if (cloudResp.schoolId != null && cloudResp.schoolId!.isNotEmpty) {
        finalSchoolId = cloudResp.schoolId!;
      }
      if (cloudResp.paymentReference.isNotEmpty) {
        paymentReference = cloudResp.paymentReference;
      }
      if (cloudResp.iban.isNotEmpty) {
        effectiveIban = cloudResp.iban;
      }
      if (cloudResp.blikPhone.isNotEmpty) {
        effectiveBlikPhone = cloudResp.blikPhone;
      }
      if (cloudResp.amountNetGrosze >= 0) {
        serverNetGrosze = cloudResp.amountNetGrosze;
      }
      if (cloudResp.amountGrossGrosze >= 0) {
        serverGrossGrosze = cloudResp.amountGrossGrosze;
      }

      if (orderStatus == 'paid' &&
          cloudResp.schoolId != null &&
          cloudResp.schoolId!.isNotEmpty) {
        vouchers = await gateway.issueStarterVouchers(
          schoolId: cloudResp.schoolId!,
          count: cloudResp.vouchersQuantity > 0
              ? cloudResp.vouchersQuantity
              : plan.voucherCount,
          category: request.category,
          durationDays: plan.durationDays,
          groupName: groupLabel,
        );
      }
    } else {
      // Ścieżka wyłącznie dla izolowanych testów jednostkowych/widżetowych (`flutter test`).
      final int salt = timestamp.microsecondsSinceEpoch & 0x7FFFFFFF;
      final List<OskAdminVoucherRecord> testVouchers = <OskAdminVoucherRecord>[];
      for (int i = 0; i < plan.voucherCount; i++) {
        final String code = OskVoucherService.generateBatchVoucherCode(
          schoolId: derivedSchoolCode,
          sequenceIndex: i + 1,
          category: request.category,
          durationDays: plan.durationDays,
          salt: salt + i * 31,
        );
        testVouchers.add(
          OskAdminVoucherRecord(
            code: code,
            category: request.category.code,
            durationDays: plan.durationDays,
            groupName: groupLabel,
            status: OskAdminVoucherStatus.free,
            createdAt: timestamp,
          ),
        );
      }
      vouchers = testVouchers;
    }

    // 1. Konfiguracja OskSchoolBrandingModel i zapis w rejestrze Co-Brandingu.
    final OskSchoolBrandingModel branding = OskSchoolBrandingModel(
      schoolId: finalSchoolId,
      schoolName: request.schoolName.trim(),
      city: city,
      oskRegistryNumber: request.oskRegistryNumber.trim().toUpperCase(),
      phoneNumber: request.phone.trim(),
      email: request.email.trim(),
      address: request.address.trim(),
      accentColorHex: request.accentColorHex,
    );

    final OskSchoolBrandingRegistry registry =
        brandingRegistry ?? OskSchoolBrandingRegistry.instance;
    await registry.saveCustomBranding(branding, prefs: prefs);

    // 2. Arkusz A4 do wydruku w biurze OSK (jeśli kody zostały już wydane).
    final String voucherPrintSheetHtml;
    if (vouchers.isNotEmpty) {
      final OskAdminSchoolProfile adminSchoolProfile = OskAdminSchoolProfile(
        schoolCode: branding.schoolId,
        schoolName: branding.schoolName,
        registryNumber: branding.oskRegistryNumber,
        city: branding.city,
        address: branding.address,
        leadInstructorName: 'Biuro OSK',
        wordCenterName: 'WORD ${branding.city}',
        accentColorHex: branding.accentColorHex,
      );
      voucherPrintSheetHtml = OskVoucherPrintSheetGenerator.buildPrintableA4Html(
        school: adminSchoolProfile,
        records: vouchers,
        schoolPhone: branding.phoneNumber,
      );
    } else {
      voucherPrintSheetHtml = '';
    }

    final OskB2bInvoiceDocument invoice = buildInvoiceDocument(
      orderId: finalOrderId,
      issuedAt: timestamp,
      request: request,
      plan: plan,
      formattedNip: formattedNip,
      legalConfig: resolvedLegal,
      paymentMethod: effectivePaymentMethod,
      paymentReference: paymentReference,
      ibanOverride: effectiveIban,
      blikPhoneOverride: effectiveBlikPhone,
      orderStatus: orderStatus,
      overrideNetGrosze: serverNetGrosze,
      overrideGrossGrosze: serverGrossGrosze,
    );

    final OskRodoDpaDocument rodo = buildRodoDpaDocument(
      orderId: finalOrderId,
      signedAt: timestamp,
      request: request,
      formattedNip: formattedNip,
      legalConfig: resolvedLegal,
    );

    if (prefs != null) {
      await _persistOrderSummary(
        prefs: prefs,
        orderId: finalOrderId,
        createdAt: timestamp,
        request: request,
        plan: plan,
        orderStatus: orderStatus,
        paymentReference: paymentReference,
        voucherCodes: vouchers.map((OskAdminVoucherRecord v) => v.code).toList(),
      );
    }

    return OskB2bOrderResult(
      orderId: finalOrderId,
      createdAt: timestamp,
      request: request,
      plan: plan,
      schoolBranding: branding,
      generatedVouchers: List<OskAdminVoucherRecord>.unmodifiable(vouchers),
      voucherPrintSheetHtml: voucherPrintSheetHtml,
      invoiceDocument: invoice,
      rodoDpaDocument: rodo,
      orderStatus: orderStatus,
      paymentMethod: effectivePaymentMethod,
      paymentReference: paymentReference,
      iban: effectiveIban,
      blikPhone: effectiveBlikPhone,
    );
  }

  /// Buduje Dokument Rozliczeniowy (Faktura Proforma / Rachunek B2B w koszty OSK)
  /// z danymi sprzedawcy z `platform_config/legal_entity` oraz instrukcją przelewu / BLIKa.
  static OskB2bInvoiceDocument buildInvoiceDocument({
    required String orderId,
    required DateTime issuedAt,
    required OskB2bOrderRequest request,
    required OskB2bPlanSpec plan,
    required String formattedNip,
    PlatformLegalEntityConfig? legalConfig,
    OskB2bPaymentMethod? paymentMethod,
    String? paymentReference,
    String? ibanOverride,
    String? blikPhoneOverride,
    String orderStatus = 'pending_transfer',
    int? overrideNetGrosze,
    int? overrideGrossGrosze,
  }) {
    final PlatformLegalEntityConfig legal =
        legalConfig ?? PlatformLegalConfigService.instance.current;
    final String sellerName = legal.displaySellerName;
    final String sellerNip = legal.displaySellerNip;
    final String sellerAddress = legal.displaySellerAddress;
    final String iban =
        (ibanOverride != null && ibanOverride.trim().isNotEmpty)
            ? ibanOverride.trim()
            : legal.iban.trim();
    final String blikPhone =
        (blikPhoneOverride != null && blikPhoneOverride.trim().isNotEmpty)
            ? blikPhoneOverride.trim()
            : legal.blikPhone.trim();

    final int effectiveGrossGrosze = overrideGrossGrosze ?? plan.grossPriceGrosze;
    final int effectiveNetGrosze = overrideNetGrosze ?? plan.netPriceGrosze;
    final int effectiveVatGrosze =
        (effectiveGrossGrosze - effectiveNetGrosze).clamp(0, effectiveGrossGrosze);
    final int effectiveVatPercent =
        effectiveVatGrosze == 0 ? 0 : plan.vatRatePercent;

    final bool isZero = effectiveGrossGrosze == 0;
    final OskB2bPaymentMethod resolvedMethod =
        paymentMethod ?? request.effectivePaymentMethod;
    final String docNumber = isZero
        ? orderId
        : (orderId.startsWith('ZAM-OSK')
            ? orderId.replaceFirst('ZAM-OSK', 'PRO-OSK')
            : 'PRO-OSK-$orderId');
    final String resolvedPaymentRef =
        (paymentReference != null && paymentReference.trim().isNotEmpty)
            ? paymentReference.trim()
            : orderId;
    final String docTitle = isZero
        ? 'POTWIERDZENIE ZAMÓWIENIA B2B / RACHUNEK (PAKIET TESTOWY 0,00 ZŁ)'
        : 'FAKTURA PROFORMA / RACHUNEK B2B';
    final DateTime dueAt = issuedAt.add(const Duration(days: 14));
    final String itemDescription =
        '${plan.title} — licencja B2B dla OSK (${plan.voucherCount} kodów dostępu, kat. ${request.category.code}, nr rejestru OSK ${request.oskRegistryNumber.trim().toUpperCase()})';

    final String issuedStr = _formatDatePl(issuedAt);
    final String dueStr = _formatDatePl(dueAt);
    final String netStr = OskB2bPlanSpec.formatPlnFromGrosze(effectiveNetGrosze);
    final String vatStr = OskB2bPlanSpec.formatPlnFromGrosze(effectiveVatGrosze);
    final String grossStr =
        OskB2bPlanSpec.formatPlnFromGrosze(effectiveGrossGrosze);
    final String paymentStatus = isZero
        ? 'Pakiet startowy testowy — bezpłatny (0,00 zł brutto)'
        : (resolvedMethod == OskB2bPaymentMethod.blikPhone
            ? 'BLIK na telefon lub przelew bankowy B2B — termin płatności 14 dni (do $dueStr)'
            : 'Przelew bankowy B2B (IBAN) lub BLIK na telefon — termin płatności 14 dni (do $dueStr)');

    final String paymentInstructionsHtml = isZero
        ? ''
        : '''
  <section class="payment-box">
    <div class="party-label">Instrukcja Opłacenia Proformy / Rachunku B2B (Przelew lub BLIK na telefon)</div>
    <p><strong>1. Przelew bankowy (IBAN):</strong> ${_escapeHtml(iban.isNotEmpty ? iban : 'Skonfiguruj iban w platform_config/legal_entity')}</p>
    <p><strong>2. BLIK na telefon:</strong> ${_escapeHtml(blikPhone.isNotEmpty ? blikPhone : 'Skonfiguruj blikPhone w platform_config/legal_entity')}</p>
    <p><strong>3. Obowiązkowy tytuł przelewu:</strong> <code>${_escapeHtml(resolvedPaymentRef)}</code> (Zamówienie: ${_escapeHtml(orderId)})</p>
    <p><strong>4. Kwota do zapłaty:</strong> <strong>$grossStr</strong> • Termin płatności: <strong>$dueStr</strong></p>
  </section>''';

    final String legalFormHtml = legal.legalForm.trim().isNotEmpty
        ? '<br/>Forma prawna: ${_escapeHtml(legal.legalForm.trim())}'
        : '';
    final String supportEmailHtml = legal.supportEmail.trim().isNotEmpty
        ? '<br/>E-mail: ${_escapeHtml(legal.supportEmail.trim())}'
        : '';
    final String vatNoteHtml = legal.vatExemptionNote.trim().isNotEmpty
        ? '<br/><strong>Podstawa podatkowa:</strong> ${_escapeHtml(legal.vatExemptionNote.trim())}'
        : '';

    final String html = '''<!DOCTYPE html>
<html lang="pl">
<head>
  <meta charset="utf-8" />
  <title>${_escapeHtml(docTitle)} – ${_escapeHtml(docNumber)}</title>
  <style>
    @page { size: A4; margin: 14mm; }
    * { box-sizing: border-box; }
    body {
      font-family: Inter, -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Arial, sans-serif;
      color: #0F172A;
      margin: 0;
      padding: 24px;
      background: #FFFFFF;
      font-size: 12px;
      line-height: 1.5;
    }
    .header { display: flex; justify-content: space-between; border-bottom: 2px solid #2563EB; padding-bottom: 12px; margin-bottom: 20px; }
    .doc-title { font-size: 17px; font-weight: 800; color: #0F172A; margin: 0 0 4px 0; }
    .doc-num { font-size: 14px; font-weight: 700; color: #2563EB; margin: 0; }
    .meta { text-align: right; font-size: 11px; color: #475569; }
    .parties { display: grid; grid-template-columns: 1fr 1fr; gap: 16px; margin-bottom: 20px; }
    .party-box { border: 1px solid #CBD5E1; border-radius: 8px; padding: 12px; background: #F8FAFC; }
    .party-label { font-size: 10px; font-weight: 700; text-transform: uppercase; color: #64748B; margin-bottom: 6px; letter-spacing: 0.04em; }
    .payment-box { border: 1.5px solid #2563EB; border-radius: 8px; padding: 12px 14px; background: #EFF6FF; margin-bottom: 18px; }
    .payment-box p { margin: 4px 0; }
    table { width: 100%; border-collapse: collapse; margin-bottom: 18px; }
    th, td { border: 1px solid #CBD5E1; padding: 8px 10px; text-align: left; }
    th { background: #EFF6FF; font-size: 11px; font-weight: 700; color: #1E3A8A; }
    td.num, th.num { text-align: right; white-space: nowrap; }
    .summary { display: flex; justify-content: flex-end; margin-bottom: 20px; }
    .summary-box { width: 280px; border: 1px solid #CBD5E1; border-radius: 8px; padding: 12px; background: #F8FAFC; }
    .summary-row { display: flex; justify-content: space-between; margin-bottom: 4px; }
    .summary-total { border-top: 1px solid #94A3B8; padding-top: 6px; margin-top: 6px; font-size: 14px; font-weight: 800; color: #0F172A; }
    .footer { border-top: 1px solid #E2E8F0; padding-top: 12px; font-size: 11px; color: #475569; }
  </style>
</head>
<body>
  <header class="header">
    <div>
      <h1 class="doc-title">${_escapeHtml(docTitle)}</h1>
      <p class="doc-num">Nr: ${_escapeHtml(docNumber)}</p>
    </div>
    <div class="meta">
      <div>Data wystawienia: <strong>$issuedStr</strong></div>
      <div>Data sprzedaży / aktywacji: <strong>$issuedStr</strong></div>
      <div>Termin płatności: <strong>$dueStr</strong></div>
    </div>
  </header>

  <section class="parties">
    <div class="party-box">
      <div class="party-label">Sprzedawca / Wydawca Platformy</div>
      <strong>${_escapeHtml(sellerName)}</strong>$legalFormHtml<br/>
      NIP: ${_escapeHtml(sellerNip)}<br/>
      ${_escapeHtml(sellerAddress)}$supportEmailHtml
    </div>
    <div class="party-box">
      <div class="party-label">Nabywca (Ośrodek Szkolenia Kierowców)</div>
      <strong>${_escapeHtml(request.schoolName.trim())}</strong><br/>
      NIP: ${_escapeHtml(formattedNip)}<br/>
      Nr w rejestrze OSK: ${_escapeHtml(request.oskRegistryNumber.trim().toUpperCase())}<br/>
      ${_escapeHtml(request.address.trim())}<br/>
      E-mail: ${_escapeHtml(request.email.trim())} | Tel.: ${_escapeHtml(request.phone.trim())}
    </div>
  </section>

  $paymentInstructionsHtml

  <table>
    <thead>
      <tr>
        <th>Lp.</th>
        <th>Nazwa towaru / usługi B2B</th>
        <th class="num">Ilość</th>
        <th class="num">Wartość netto</th>
        <th class="num">VAT</th>
        <th class="num">Kwota VAT</th>
        <th class="num">Wartość brutto</th>
      </tr>
    </thead>
    <tbody>
      <tr>
        <td>1</td>
        <td>${_escapeHtml(itemDescription)}</td>
        <td class="num">1 pakiet</td>
        <td class="num">$netStr</td>
        <td class="num">$effectiveVatPercent%</td>
        <td class="num">$vatStr</td>
        <td class="num"><strong>$grossStr</strong></td>
      </tr>
    </tbody>
  </table>

  <div class="summary">
    <div class="summary-box">
      <div class="summary-row"><span>Razem netto:</span><span>$netStr</span></div>
      <div class="summary-row"><span>Podatek VAT ($effectiveVatPercent%):</span><span>$vatStr</span></div>
      <div class="summary-row summary-total"><span>Do zapłaty brutto:</span><span>$grossStr</span></div>
    </div>
  </div>

  <footer class="footer">
    <strong>Forma rozliczenia:</strong> ${_escapeHtml(paymentStatus)}.$vatNoteHtml<br/>
    Dokument wygenerowany elektronicznie w samoobsługowym systemie B2B Nauka Jazdy OSK i stanowi podstawę do ujęcia w kosztach działalności Ośrodka Szkolenia Kierowców.
  </footer>
</body>
</html>''';

    return OskB2bInvoiceDocument(
      documentNumber: docNumber,
      documentTitle: docTitle,
      issuedAt: issuedAt,
      paymentDueAt: dueAt,
      sellerName: sellerName,
      sellerNip: sellerNip,
      sellerAddress: sellerAddress,
      buyerName: request.schoolName.trim(),
      buyerNip: formattedNip,
      buyerAddress: request.address.trim(),
      buyerOskRegistryNumber: request.oskRegistryNumber.trim().toUpperCase(),
      buyerEmail: request.email.trim(),
      itemDescription: itemDescription,
      quantity: 1,
      netAmountGrosze: effectiveNetGrosze,
      vatRatePercent: effectiveVatPercent,
      vatAmountGrosze: effectiveVatGrosze,
      grossAmountGrosze: effectiveGrossGrosze,
      isPaidZeroOrder: isZero,
      printableHtml: html,
      paymentMethod: resolvedMethod.cloudValue,
      paymentReference: resolvedPaymentRef,
      iban: iban,
      blikPhone: blikPhone,
      vatExemptionNote: legal.vatExemptionNote.trim(),
      supportEmail: legal.supportEmail.trim(),
      orderStatus: orderStatus,
    );
  }

  /// Buduje pełny tekst i wersję A4 HTML Umowy Powierzenia Przetwarzania Danych Osobowych (RODO art. 28).
  static OskRodoDpaDocument buildRodoDpaDocument({
    required String orderId,
    required DateTime signedAt,
    required OskB2bOrderRequest request,
    required String formattedNip,
    PlatformLegalEntityConfig? legalConfig,
  }) {
    final PlatformLegalEntityConfig legal =
        legalConfig ?? PlatformLegalConfigService.instance.current;
    final String processorName = legal.displaySellerName;
    final String processorAddress = legal.displaySellerAddress;
    final String processorNip = legal.displaySellerNip;
    final String processorContact = legal.effectiveRodoEmail.isNotEmpty
        ? ' | E-mail RODO: ${legal.effectiveRodoEmail}'
        : '';

    final String agreementNumber = orderId.startsWith('ZAM-OSK')
        ? orderId.replaceFirst('ZAM-OSK', 'RODO-OSK')
        : 'RODO-OSK-$orderId';
    final String dateStr = _formatDatePl(signedAt);
    final String timeStr =
        '${signedAt.hour.toString().padLeft(2, '0')}:${signedAt.minute.toString().padLeft(2, '0')}';
    final String controllerName = request.schoolName.trim();
    final String controllerAddress = request.address.trim();
    final String controllerRegistry =
        request.oskRegistryNumber.trim().toUpperCase();
    final String controllerEmail = request.email.trim();
    final String controllerPhone = request.phone.trim();

    final String signatureInput =
        '$agreementNumber|$controllerName|$formattedNip|$controllerRegistry|${signedAt.toIso8601String()}';
    final String signatureHash = sha256
        .convert(utf8.encode(signatureInput))
        .toString()
        .toUpperCase();

    final String plainText = '''
UMOWA POWIERZENIA PRZETWARZANIA DANYCH OSOBOWYCH (RODO ART. 28)
Nr umowy: $agreementNumber
Data zawarcia elektronicznego: $dateStr, godz. $timeStr

STRONY UMOWY:
1. Administrator Danych (Szkoła Jazdy OSK):
   $controllerName
   Adres siedziby: $controllerAddress
   NIP: $formattedNip | Nr w rejestrze przedsiębiorców OSK: $controllerRegistry
   E-mail: $controllerEmail | Tel.: $controllerPhone

2. Podmiot Przetwarzający (Wydawca Platformy):
   $processorName
   Adres: $processorAddress | NIP: $processorNip$processorContact

§ 1. Przedmiot i czas trwania powierzenia
1. Administrator powierza Podmiotowi Przetwarzającemu dane osobowe kursantów OSK do przetwarzania w trybie art. 28 Rozporządzenia Parlamentu Europejskiego i Rady (UE) 2016/679 (RODO), wyłącznie w celu świadczenia usług e-learningu teoretycznego, ewidencji czasu nauki (art. 23 ustawy o kierujących pojazdami) oraz generowania protokołów egzaminu wewnętrznego OSK.
2. Umowa zostaje zawarta na czas trwania współpracy B2B oraz ważności wykupionych pakietów kodów lub abonamentu OSK.

§ 2. Zakres i kategorie powierzonych danych osobowych
Podmiot Przetwarzający przetwarza w imieniu Administratora następujące dane kursantów:
- imię i nazwisko kursanta,
- opcjonalny numer PKK (Profil Kandydata na Kierowcę),
- opcjonalny adres e-mail lub numer telefonu (wyłącznie do dostarczenia kodu dostępu lub przypomnień),
- wyniki szkolenia teoretycznego: czas nauki w 15 modułach, postępy działów, odpowiedzi i wyniki Egzaminu Wewnętrznego OSK.

§ 3. Obowiązki Podmiotu Przetwarzającego (art. 28 ust. 3 RODO)
1. Przetwarzanie danych odbywa się wyłącznie na udokumentowane polecenie Administratora (reprezentowane przez wygenerowanie kodów lub dodanie kursanta w Panelu OSK).
2. Osoby upoważnione do przetwarzania danych po stronie Podmiotu Przetwarzającego zobowiązane są do zachowania tajemnicy.
3. Podmiot Przetwarzający stosuje odpowiednie środki techniczne i organizacyjne (art. 32 RODO), w tym szyfrowanie transmisji, kontrolę integralności protokołów skrótem SHA-256 oraz separację danych pomiędzy szkołami jazdy.
4. Podmiot Przetwarzający nie przekazuje danych poza Europejski Obszar Gospodarczy (EOG) i wspiera Administratora w realizacji praw osób, których dane dotyczą (art. 15–22 RODO).
5. Po zakończeniu świadczenia usług Podmiot Przetwarzający usuwa lub zwraca Administratorowi wszelkie dane osobowe, chyba że przepisy prawa wymagają ich dalszego przechowywania.

§ 4. Zgłaszanie naruszeń ochrony danych
Podmiot Przetwarzający zgłasza Administratorowi wszelkie stwierdzone naruszenia ochrony danych osobowych bez zbędnej zwłoki, nie później niż w ciągu 24 godzin od stwierdzenia naruszenia, na adres: $controllerEmail.

§ 5. Postanowienia końcowe i podpis elektroniczny
Akceptacja niniejszej umowy w formularzu B2B stanowi jej wiążące zawarcie w formie dokumentowej/elektronicznej (art. 77^2 k.c.).
Skrót weryfikacyjny podpisu SHA-256: $signatureHash
'''.trim();

    final String html = '''<!DOCTYPE html>
<html lang="pl">
<head>
  <meta charset="utf-8" />
  <title>Umowa Powierzenia RODO art. 28 – ${_escapeHtml(agreementNumber)}</title>
  <style>
    @page { size: A4; margin: 14mm; }
    * { box-sizing: border-box; }
    body {
      font-family: Inter, -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Arial, sans-serif;
      color: #0F172A;
      margin: 0;
      padding: 24px;
      background: #FFFFFF;
      font-size: 11.5px;
      line-height: 1.55;
    }
    h1 { font-size: 16px; font-weight: 800; margin: 0 0 4px 0; color: #0F172A; }
    .sub { font-size: 12px; font-weight: 700; color: #2563EB; margin-bottom: 16px; }
    .stamp {
      border: 1.5px solid #10B981;
      background: #ECFDF5;
      border-radius: 8px;
      padding: 10px 12px;
      margin-top: 18px;
      font-size: 11px;
      color: #065F46;
    }
    pre {
      white-space: pre-wrap;
      font-family: inherit;
      margin: 0;
    }
  </style>
</head>
<body>
  <h1>UMOWA POWIERZENIA PRZETWARZANIA DANYCH OSOBOWYCH (RODO ART. 28)</h1>
  <div class="sub">Nr: ${_escapeHtml(agreementNumber)} • Podpisano elektronicznie: $dateStr $timeStr</div>
  <pre>${_escapeHtml(plainText)}</pre>
  <div class="stamp">
    <strong>PODPISANO ELEKTRONICZNIE W SYSTEMIE B2B NAUKA JAZDY OSK</strong><br/>
    Administrator: ${_escapeHtml(controllerName)} (NIP: ${_escapeHtml(formattedNip)})<br/>
    Procesor: ${_escapeHtml(processorName)} (NIP: ${_escapeHtml(processorNip)})<br/>
    Znacznik czasu: $dateStr $timeStr • SHA-256: ${_escapeHtml(signatureHash)}
  </div>
</body>
</html>''';

    return OskRodoDpaDocument(
      agreementNumber: agreementNumber,
      signedAt: signedAt,
      controllerName: controllerName,
      controllerNip: formattedNip,
      controllerAddress: controllerAddress,
      controllerOskRegistryNumber: controllerRegistry,
      controllerEmail: controllerEmail,
      processorName: processorName,
      signatureSha256: signatureHash,
      plainText: plainText,
      printableHtml: html,
    );
  }

  /// Buduje podgląd Umowy Powierzenia RODO (art. 28) offline przed wysłaniem zamówienia.
  static String buildOfflineRodoPreviewText({
    String schoolName = '',
    String nip = '',
    String address = '',
    String oskRegistryNumber = '',
    String email = '',
    String phone = '',
    PlatformLegalEntityConfig? legalConfig,
  }) {
    final OskB2bOrderRequest dummy = OskB2bOrderRequest(
      schoolName: schoolName.trim().isEmpty
          ? '[Nazwa Twojej Szkoły Jazdy OSK]'
          : schoolName.trim(),
      nip: nip.trim().isEmpty ? '[NIP Szkoły Jazdy]' : formatPolishNip(nip),
      address: address.trim().isEmpty
          ? '[Adres siedziby OSK]'
          : address.trim(),
      oskRegistryNumber: oskRegistryNumber.trim().isEmpty
          ? '[Numer w rejestrze OSK]'
          : oskRegistryNumber.trim(),
      email: email.trim().isEmpty ? '[biuro@twoj-osk.pl]' : email.trim(),
      phone: phone.trim().isEmpty ? '[Telefon OSK]' : phone.trim(),
      planType: OskB2bPlanType.starterTrial10,
      acceptedB2bTerms: true,
      acceptedRodoDpa: true,
    );
    return buildRodoDpaDocument(
      orderId: 'ZAM-OSK/PODGLAD',
      signedAt: DateTime.now(),
      request: dummy,
      formattedNip: dummy.nip,
      legalConfig: legalConfig,
    ).plainText;
  }

  static Future<void> _persistOrderSummary({
    required SharedPreferences prefs,
    required String orderId,
    required DateTime createdAt,
    required OskB2bOrderRequest request,
    required OskB2bPlanSpec plan,
    required String orderStatus,
    required String paymentReference,
    required List<String> voucherCodes,
  }) async {
    final List<Object?> existing = <Object?>[];
    final String? raw = prefs.getString(keyOrdersHistoryJson);
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(raw);
        if (decoded is List) {
          existing.addAll(decoded);
        }
      } catch (_) {
        // Ignorujemy uszkodzoną historię.
      }
    }

    existing.insert(0, <String, Object?>{
      'orderId': orderId,
      'createdAt': createdAt.toIso8601String(),
      'planId': plan.id,
      'orderStatus': orderStatus,
      'paymentReference': paymentReference,
      'grossPriceGrosze': plan.grossPriceGrosze,
      'voucherCount': voucherCodes.length,
      'request': request.toJson(),
      'voucherCodes': voucherCodes,
    });

    await prefs.setString(keyOrdersHistoryJson, jsonEncode(existing));
  }

  static String _formatDatePl(DateTime dt) {
    final String d = dt.day.toString().padLeft(2, '0');
    final String m = dt.month.toString().padLeft(2, '0');
    return '$d.$m.${dt.year}';
  }

  static String _stripPolishDiacritics(String input) {
    const Map<String, String> map = <String, String>{
      'Ą': 'A',
      'Ć': 'C',
      'Ę': 'E',
      'Ł': 'L',
      'Ń': 'N',
      'Ó': 'O',
      'Ś': 'S',
      'Ź': 'Z',
      'Ż': 'Z',
    };
    final StringBuffer sb = StringBuffer();
    for (int i = 0; i < input.length; i++) {
      final String ch = input[i];
      sb.write(map[ch] ?? ch);
    }
    return sb.toString();
  }

  static String _escapeHtml(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }
}
