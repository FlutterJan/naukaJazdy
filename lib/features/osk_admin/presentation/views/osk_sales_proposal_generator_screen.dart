import 'dart:async';
import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/services/osk_qr_matrix.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_b2b_sales_pitch_demo_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_voucher_print_preview_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_voucher_print_sheet_generator.dart';

/// Wiersz porównania funkcji w spersonalizowanej ofercie handlowej OSK.
@immutable
class OskProposalComparisonRow {
  final String feature;
  final String traditionalValue;
  final String ourPlatformValue;

  const OskProposalComparisonRow({
    required this.feature,
    required this.traditionalValue,
    required this.ourPlatformValue,
  });
}

/// Kompletny, wygenerowany w locie spersonalizowany pakiet wdrożeniowy A4 (2 strony)
/// wraz z 10 prawdziwymi, kryptograficznie podpisanymi kodami testowymi PRO.
@immutable
class OskSalesProposalBundle {
  final String schoolName;
  final String city;
  final int monthlyStudents;
  final String normalizedSchoolId;
  final OskAdminSchoolProfile schoolProfile;
  final OskSchoolBrandingModel branding;
  final OskB2bSavingsQuote savingsVsTraditional;
  final OskB2bSavingsQuote savingsVsOnline;
  final List<OskAdminVoucherRecord> starterVouchers;
  final DateTime generatedAt;

  const OskSalesProposalBundle({
    required this.schoolName,
    required this.city,
    required this.monthlyStudents,
    required this.normalizedSchoolId,
    required this.schoolProfile,
    required this.branding,
    required this.savingsVsTraditional,
    required this.savingsVsOnline,
    required this.starterVouchers,
    required this.generatedAt,
  });

  List<String> get codes =>
      starterVouchers.map((OskAdminVoucherRecord v) => v.code).toList();

  String get proposalHeadline =>
      'Dedykowana propozycja wdrożenia Platformy E-Learningowej i Egzaminu Wewnętrznego z AI Instruktorem dla: $schoolName ($city)';
}

/// Silnik generujący spersonalizowane pakiety sprzedażowe A4 (Strona 1: List + Oszczędności,
/// Strona 2: 8+2 Kart Startowych QR) oraz 10 działających kodów PRO dla dowolnego OSK.
class OskSalesProposalGeneratorService {
  const OskSalesProposalGeneratorService._();

  static const int starterCodesCount = 10;
  static const int starterDurationDays = 90;

  static const List<OskProposalComparisonRow> comparisonRows =
      <OskProposalComparisonRow>[
    OskProposalComparisonRow(
      feature: 'E-Wykłady 30h z nadzorem czasu (Art. 23)',
      traditionalValue: 'Brak lub osobny system',
      ourPlatformValue: '15 modułów + Anti-Skip Timer',
    ),
    OskProposalComparisonRow(
      feature: 'Egzamin Wewnętrzny + Protokół A4',
      traditionalValue: 'Ręczne druki papierowe',
      ourPlatformValue: 'Automatyczny protokół A4 + QR',
    ),
    OskProposalComparisonRow(
      feature: 'AI Instruktor 24/7 przy każdym pytaniu',
      traditionalValue: 'Brak',
      ourPlatformValue: 'Tak (offline + online, 4 języki)',
    ),
    OskProposalComparisonRow(
      feature: 'Oficjalne znaki drogowe (Czerwona Księga)',
      traditionalValue: 'Statyczne miniatury',
      ourPlatformValue: '359 wektorów SVG 1:1 + symulator 2D',
    ),
    OskProposalComparisonRow(
      feature: 'Co-Branding z nazwą Twojego OSK',
      traditionalValue: 'Logo dostawcy kodów',
      ourPlatformValue: 'Twoja nazwa szkoły w całej aplikacji',
    ),
    OskProposalComparisonRow(
      feature: 'Koszt roczny przy dużej liczbie kursantów',
      traditionalValue: '18–25 zł za każdego kursanta',
      ourPlatformValue: 'Stałe 149 zł/mies. bez limitu',
    ),
  ];

  /// Normalizuje nazwę szkoły jazdy do bezpiecznego identyfikatora `2..12` znaków A-Z0-9
  /// (np. `OSK Auto-Szkoła` -> `AUTOSZKOLA`).
  static String normalizeSchoolId(String rawName) {
    String upper = rawName.toUpperCase();
    const Map<String, String> polishMap = <String, String>{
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
    polishMap.forEach((String k, String v) {
      upper = upper.replaceAll(k, v);
    });

    // Usuń wiodące "OSK " jeśli występują, aby prefiks OSK- nie dublował się w kodzie.
    upper = upper.replaceFirst(RegExp(r'^\s*OSK\b[\s\-]*'), '');
    final String alnum = upper.replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (alnum.length < 2) {
      return 'SZKOLA';
    }
    return alnum.length > 12 ? alnum.substring(0, 12) : alnum;
  }

  /// Tworzy kompletny pakiet handlowy A4 z podglądem 10 kodów PRO (`B90`).
  ///
  /// Do wydania prawdziwych kodów aktywnych w bazie Firestore użyj [issueStarterProposalOnline].
  static OskSalesProposalBundle generateBundle({
    required String schoolName,
    required String city,
    required int monthlyStudents,
    String? registryNumber,
    int? salt,
    DateTime? now,
  }) {
    final String cleanName = schoolName.trim();
    if (cleanName.isEmpty) {
      throw ArgumentError.value(
        schoolName,
        'schoolName',
        'Podaj nazwę docelowej szkoły jazdy OSK.',
      );
    }
    final String cleanCity = city.trim().isEmpty ? 'Polska' : city.trim();
    final int clampedStudents = monthlyStudents.clamp(10, 200);
    final DateTime timestamp = now ?? DateTime.now();
    final String schoolId = normalizeSchoolId(cleanName);
    final String cleanRegistry =
        (registryNumber != null && registryNumber.trim().isNotEmpty)
            ? registryNumber.trim().toUpperCase()
            : 'OSK/$schoolId/${timestamp.year}';

    final OskAdminSchoolProfile profile = OskAdminSchoolProfile(
      schoolCode: schoolId,
      schoolName: cleanName,
      registryNumber: cleanRegistry,
      city: cleanCity,
      address: '$cleanCity (Oferta B2B)',
      leadInstructorName: 'Właściciel / Kierownik OSK',
      wordCenterName: 'WORD $cleanCity',
      accentColorHex: 0xFF2563EB,
    );

    final OskSchoolBrandingModel branding = OskSchoolBrandingModel(
      schoolId: schoolId,
      schoolName: cleanName,
      city: cleanCity,
      accentColorHex: 0xFF2563EB,
    );

    final OskB2bSavingsQuote vsTraditional = OskB2bSavingsQuote.calculate(
      monthlyStudents: clampedStudents,
      competitorTier: OskCompetitorTier.traditionalWithBook,
      pricingPlan: OskOurPricingPlan.schoolSubscription,
    );

    final OskB2bSavingsQuote vsOnline = OskB2bSavingsQuote.calculate(
      monthlyStudents: clampedStudents,
      competitorTier: OskCompetitorTier.standardOnlineCodes,
      pricingPlan: OskOurPricingPlan.schoolSubscription,
    );

    final List<OskAdminVoucherRecord> vouchers = <OskAdminVoucherRecord>[];
    for (int i = 0; i < starterCodesCount; i++) {
      final String code = OskVoucherService.generateBatchVoucherCode(
        schoolId: schoolId,
        sequenceIndex: i + 1,
        category: LicenseCategory.b,
        durationDays: starterDurationDays,
        salt: salt,
      );
      vouchers.add(
        OskAdminVoucherRecord(
          code: code,
          category: LicenseCategory.b.code,
          durationDays: starterDurationDays,
          status: OskAdminVoucherStatus.free,
          createdAt: timestamp,
          groupName: 'Pakiet Startowy ($cleanCity)',
          assignedStudentName: 'Kursant #${i + 1}',
        ),
      );
    }

    return OskSalesProposalBundle(
      schoolName: cleanName,
      city: cleanCity,
      monthlyStudents: clampedStudents,
      normalizedSchoolId: schoolId,
      schoolProfile: profile,
      branding: branding,
      savingsVsTraditional: vsTraditional,
      savingsVsOnline: vsOnline,
      starterVouchers: List<OskAdminVoucherRecord>.unmodifiable(vouchers),
      generatedAt: timestamp,
    );
  }

  /// Tworzy realną pulę 10 kodów startowych po stronie serwera przez Cloud Functions
  /// `createB2bOrder` (`starter_trial_10`, jeśli brak `existingSchoolId`) oraz `issueOskVoucherBatch`.
  static Future<OskSalesProposalBundle> issueStarterProposalOnline({
    required String schoolName,
    required String city,
    required int monthlyStudents,
    String? existingSchoolId,
    String? nip,
    String? registryNumber,
    String? billingEmail,
    OskVoucherService? voucherService,
    FirebaseFunctions? functions,
    Future<Map<String, dynamic>> Function(
      String functionName,
      Map<String, dynamic> parameters,
    )? callOverride,
    DateTime? now,
  }) async {
    final String cleanName = schoolName.trim();
    if (cleanName.length < 2) {
      throw ArgumentError.value(
        schoolName,
        'schoolName',
        'Podaj pełną nazwę szkoły OSK (min. 2 znaki).',
      );
    }
    final String cleanCity = city.trim().isEmpty ? 'Polska' : city.trim();
    final int clampedStudents = monthlyStudents.clamp(10, 200);
    final DateTime timestamp = now ?? DateTime.now();
    final String schoolCode = normalizeSchoolId(cleanName);

    String resolvedSchoolId = (existingSchoolId ?? '').trim();
    final String cleanNip = (nip ?? '').replaceAll(RegExp(r'[\s-]'), '').trim();
    final String cleanRegistry = (registryNumber ?? '').trim().toUpperCase();
    final String cleanEmail = (billingEmail ?? '').trim();

    if (resolvedSchoolId.isEmpty) {
      if (!RegExp(r'^\d{10}$').hasMatch(cleanNip)) {
        throw ArgumentError.value(
          nip,
          'nip',
          'Podaj poprawny 10-cyfrowy numer NIP szkoły OSK.',
        );
      }
      if (cleanRegistry.length < 2) {
        throw ArgumentError.value(
          registryNumber,
          'registryNumber',
          'Podaj numer ewidencyjny OSK ze Starostwa.',
        );
      }
      if (!cleanEmail.contains('@')) {
        throw ArgumentError.value(
          billingEmail,
          'billingEmail',
          'Podaj poprawny adres e-mail do rozliczeń B2B.',
        );
      }
      if (callOverride == null && !FirebaseBootstrap.isAvailable) {
        throw const OskVoucherCloudException(
          status: OskVoucherValidationStatus.networkError,
          messagePl:
              'Usługa chmurowa Firebase jest niedostępna. Sprawdź połączenie z internetem.',
        );
      }

      final String rodoSha256 = sha256
          .convert(
            utf8.encode(
              'RODO-ART28-STARTER-TRIAL|$cleanNip|$cleanRegistry|$cleanName|${timestamp.toIso8601String()}',
            ),
          )
          .toString();

      final Map<String, dynamic> orderParams = <String, dynamic>{
        'schoolCode': schoolCode,
        'schoolName': cleanName,
        'nip': cleanNip,
        'registryNumber': cleanRegistry,
        'billingEmail': cleanEmail,
        'city': cleanCity,
        'planId': 'starter_trial_10',
        'vouchersQuantity': starterCodesCount,
        'rodoDocumentSha256': rodoSha256,
      };

      final Map<String, dynamic> orderResult = await _invokeFunction(
        functionName: 'createB2bOrder',
        parameters: orderParams,
        functions: functions,
        callOverride: callOverride,
      );
      resolvedSchoolId = ((orderResult['schoolId'] as String?) ?? '').trim();
      if (resolvedSchoolId.isEmpty) {
        throw const OskVoucherCloudException(
          status: OskVoucherValidationStatus.networkError,
          messagePl:
              'Serwer nie zwrócił identyfikatora szkoły OSK po utworzeniu zamówienia startowego.',
        );
      }
    }

    final OskIssueVoucherBatchResult batchResult;
    if (callOverride != null) {
      final Map<String, dynamic> rawBatch = await _invokeFunction(
        functionName: 'issueOskVoucherBatch',
        parameters: <String, dynamic>{
          'schoolId': resolvedSchoolId,
          'count': starterCodesCount,
          'licenseCategory': LicenseCategory.b.code,
          'durationDays': starterDurationDays,
          'expiresInDays': 365,
          'batchLabel': 'Pakiet Startowy ($cleanCity)',
        },
        functions: functions,
        callOverride: callOverride,
      );
      batchResult =
          FirebaseFunctionsOskVoucherCloudAdapter.parseIssueBatchResponse(
        rawBatch,
        fallbackSchoolId: resolvedSchoolId,
        fallbackCategory: LicenseCategory.b,
        fallbackDurationDays: starterDurationDays,
      );
    } else {
      batchResult = await (voucherService ?? OskVoucherService.instance)
          .issueVoucherBatch(
        schoolId: resolvedSchoolId,
        count: starterCodesCount,
        category: LicenseCategory.b,
        durationDays: starterDurationDays,
        batchLabel: 'Pakiet Startowy ($cleanCity)',
      );
    }

    final List<OskAdminVoucherRecord> vouchers = <OskAdminVoucherRecord>[];
    for (int i = 0; i < batchResult.codes.length; i++) {
      final OskIssuedVoucherItem item = batchResult.codes[i];
      vouchers.add(
        OskAdminVoucherRecord(
          code: item.code,
          category: item.licenseCategory.code,
          durationDays: item.durationDays,
          status: OskAdminVoucherStatus.free,
          createdAt: timestamp,
          expiresAt: item.expiresAt,
          groupName: 'Pakiet Startowy ($cleanCity)',
          assignedStudentName: 'Kursant #${i + 1}',
        ),
      );
    }

    final OskAdminSchoolProfile profile = OskAdminSchoolProfile(
      schoolCode: schoolCode,
      schoolName: cleanName,
      nip: cleanNip,
      registryNumber:
          cleanRegistry.isNotEmpty ? cleanRegistry : 'OSK/$schoolCode/${timestamp.year}',
      city: cleanCity,
      address: '$cleanCity (Pakiet Startowy B2B)',
      leadInstructorName: 'Właściciel / Kierownik OSK',
      wordCenterName: 'WORD $cleanCity',
      accentColorHex: 0xFF2563EB,
      availableVouchersCount: batchResult.remainingAvailableVouchers,
    );

    final OskSchoolBrandingModel branding = OskSchoolBrandingModel(
      schoolId: resolvedSchoolId,
      schoolName: cleanName,
      city: cleanCity,
      accentColorHex: 0xFF2563EB,
    );

    final OskB2bSavingsQuote vsTraditional = OskB2bSavingsQuote.calculate(
      monthlyStudents: clampedStudents,
      competitorTier: OskCompetitorTier.traditionalWithBook,
      pricingPlan: OskOurPricingPlan.schoolSubscription,
    );

    final OskB2bSavingsQuote vsOnline = OskB2bSavingsQuote.calculate(
      monthlyStudents: clampedStudents,
      competitorTier: OskCompetitorTier.standardOnlineCodes,
      pricingPlan: OskOurPricingPlan.schoolSubscription,
    );

    return OskSalesProposalBundle(
      schoolName: cleanName,
      city: cleanCity,
      monthlyStudents: clampedStudents,
      normalizedSchoolId: schoolCode,
      schoolProfile: profile,
      branding: branding,
      savingsVsTraditional: vsTraditional,
      savingsVsOnline: vsOnline,
      starterVouchers: List<OskAdminVoucherRecord>.unmodifiable(vouchers),
      generatedAt: timestamp,
    );
  }

  static Future<Map<String, dynamic>> _invokeFunction({
    required String functionName,
    required Map<String, dynamic> parameters,
    FirebaseFunctions? functions,
    Future<Map<String, dynamic>> Function(
      String functionName,
      Map<String, dynamic> parameters,
    )? callOverride,
  }) async {
    try {
      if (callOverride != null) {
        return await callOverride(functionName, parameters)
            .timeout(const Duration(seconds: 20));
      }
      final HttpsCallable callable =
          (functions ?? FirebaseFunctions.instance).httpsCallable(functionName);
      final HttpsCallableResult<dynamic> result =
          await callable.call<dynamic>(parameters).timeout(
                const Duration(seconds: 20),
              );
      final Object? rawData = result.data;
      if (rawData is Map) {
        return rawData.map<String, dynamic>(
          (Object? key, Object? value) =>
              MapEntry<String, dynamic>(key.toString(), value),
        );
      }
      return <String, dynamic>{};
    } on OskVoucherCloudException {
      rethrow;
    } on FirebaseFunctionsException catch (error) {
      final String msg = error.message?.trim() ?? '';
      throw OskVoucherCloudException(
        status: error.code == 'unauthenticated' ||
                error.code == 'permission-denied'
            ? OskVoucherValidationStatus.unauthenticated
            : OskVoucherValidationStatus.networkError,
        messagePl: msg.isNotEmpty
            ? msg
            : 'Błąd wywołania funkcji serwera ($functionName).',
      );
    } on TimeoutException {
      throw const OskVoucherCloudException(
        status: OskVoucherValidationStatus.networkError,
        messagePl:
            'Przekroczono czas oczekiwania na odpowiedź serwera Firebase.',
      );
    } catch (_) {
      throw const OskVoucherCloudException(
        status: OskVoucherValidationStatus.networkError,
        messagePl: 'Nie udało się połączyć z serwerem Firebase.',
      );
    }
  }

  /// Buduje gotowy do druku / zapisu jako PDF 2-stronicowy dokument HTML5 A4:
  /// - Strona 1: Spersonalizowany list przewodni, wyliczenie oszczędności i tabela porównawcza
  /// - Strona 2: Arkusz 8+2 (10 kart startowych z kodami QR do wycięcia nożyczkami)
  static String buildPrintable2PageA4Html(
    OskSalesProposalBundle bundle, {
    bool autoPrint = false,
  }) {
    final String escapedSchool = _escapeHtml(bundle.schoolName);
    final String escapedCity = _escapeHtml(bundle.city);
    final String escapedHeadline = _escapeHtml(bundle.proposalHeadline);

    final StringBuffer comparisonHtml = StringBuffer();
    for (final OskProposalComparisonRow row in comparisonRows) {
      comparisonHtml.writeln('''
        <tr>
          <td>${_escapeHtml(row.feature)}</td>
          <td class="muted">${_escapeHtml(row.traditionalValue)}</td>
          <td class="highlight">${_escapeHtml(row.ourPlatformValue)}</td>
        </tr>
      ''');
    }

    final StringBuffer cardsHtml = StringBuffer();
    for (int i = 0; i < bundle.starterVouchers.length; i++) {
      final OskAdminVoucherRecord voucher = bundle.starterVouchers[i];
      final String qrSvg = OskVoucherPrintSheetGenerator.buildQrSvg(voucher.code);
      cardsHtml.writeln('''
        <article class="qr-card">
          <div class="cut">✂ Karta ${i + 1}/10</div>
          <div class="card-school">$escapedSchool • $escapedCity</div>
          <div class="card-title">DARMOWY DOSTĘP PRO (90 DNI) • KAT. ${voucher.category}</div>
          <div class="card-body">
            <div class="code-col">
              <div class="code-pill">${_escapeHtml(voucher.code)}</div>
              <ol class="steps">
                <li>Otwórz aplikację <strong>Nauka Jazdy</strong> (iOS / Android / Web).</li>
                <li>Wybierz <strong>Mam kod ze szkoły jazdy</strong> i wpisz kod lub zeskanuj QR.</li>
                <li>Korzystaj z 3549 pytań WORD, E-Wykładów 30h i AI Instruktora!</li>
              </ol>
            </div>
            <div class="qr-col">$qrSvg</div>
          </div>
        </article>
      ''');
    }

    final String autoPrintScript = autoPrint
        ? '<script>window.addEventListener("load", function () { window.print(); });</script>'
        : '';

    return '''<!DOCTYPE html>
<html lang="pl">
<head>
  <meta charset="utf-8" />
  <title>Oferta Wdrożeniowa A4 — $escapedSchool ($escapedCity)</title>
  <style>
    @page { size: A4 portrait; margin: 12mm; }
    * { box-sizing: border-box; }
    body { font-family: Inter, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; color: #0F172A; margin: 0; background: #F1F5F9; }
    .a4-page { width: 210mm; min-height: 297mm; margin: 10mm auto; padding: 14mm; background: #FFFFFF; box-shadow: 0 8px 24px rgba(15,23,42,0.08); page-break-after: always; }
    .a4-page:last-child { page-break-after: auto; }
    .top-bar { display: flex; justify-content: space-between; align-items: center; border-bottom: 2px solid #2563EB; padding-bottom: 10px; margin-bottom: 14px; }
    .brand { font-weight: 800; font-size: 16px; color: #2563EB; }
    .badge { background: #DBEAFE; color: #1D4ED8; padding: 4px 10px; border-radius: 999px; font-size: 11px; font-weight: 700; }
    h1 { font-size: 19px; line-height: 1.3; margin: 0 0 10px 0; color: #0F172A; }
    .subtitle { font-size: 13px; color: #475569; margin: 0 0 16px 0; line-height: 1.5; }
    .kpi-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 10px; margin-bottom: 16px; }
    .kpi { border: 1px solid #CBD5E1; border-radius: 10px; padding: 10px 12px; background: #F8FAFC; }
    .kpi.success { border-color: #10B981; background: #ECFDF5; }
    .kpi-label { font-size: 11px; color: #64748B; font-weight: 600; }
    .kpi-value { font-size: 18px; font-weight: 800; margin-top: 4px; color: #0F172A; }
    .kpi.success .kpi-value { color: #047857; }
    .cobrand-box { border: 2px solid #2563EB; border-radius: 12px; padding: 12px 14px; margin-bottom: 16px; background: #EFF6FF; }
    .cobrand-title { font-size: 11px; font-weight: 700; text-transform: uppercase; color: #1D4ED8; margin-bottom: 4px; }
    .cobrand-header { background: #FFFFFF; border-radius: 8px; padding: 8px 12px; border: 1px solid #BFDBFE; font-weight: 700; font-size: 13px; display: flex; justify-content: space-between; }
    table { width: 100%; border-collapse: collapse; margin-bottom: 16px; font-size: 12px; }
    th, td { border: 1px solid #E2E8F0; padding: 7px 9px; text-align: left; }
    th { background: #F8FAFC; font-weight: 700; }
    td.muted { color: #64748B; }
    td.highlight { color: #047857; font-weight: 700; background: #F0FDF4; }
    .gift-box { border: 1px dashed #2563EB; border-radius: 10px; padding: 10px 12px; background: #F8FAFC; font-size: 12px; }
    .cards-grid { display: grid; grid-template-columns: repeat(2, 1fr); gap: 8px; }
    .qr-card { border: 1.5px dashed #64748B; border-radius: 10px; padding: 9px; position: relative; background: #FFFFFF; }
    .cut { font-size: 9px; color: #64748B; text-align: right; margin-bottom: 2px; }
    .card-school { font-size: 11px; font-weight: 800; color: #1D4ED8; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
    .card-title { font-size: 9px; font-weight: 700; color: #0F172A; margin: 3px 0 6px 0; }
    .card-body { display: flex; gap: 8px; align-items: center; }
    .code-col { flex: 1; }
    .code-pill { font-family: monospace; font-size: 11px; font-weight: 800; background: #EFF6FF; border: 1px solid #93C5FD; padding: 4px 6px; border-radius: 6px; color: #1E3A8A; margin-bottom: 5px; }
    .steps { margin: 0; padding-left: 14px; font-size: 8.5px; color: #334155; line-height: 1.35; }
    .qr-col { width: 62px; height: 62px; flex-shrink: 0; }
    .qr-col svg { width: 100%; height: 100%; display: block; }
    @media print {
      body { background: #FFFFFF; }
      .a4-page { margin: 0; box-shadow: none; width: auto; min-height: auto; padding: 0; }
    }
  </style>
</head>
<body>
  <section class="a4-page">
    <header class="top-bar">
      <div class="brand">NAUKA JAZDY OSK PRO • PAKIET WDROŻENIOWY A4</div>
      <div class="badge">STRONA 1/2 • OFERTA DLA $escapedSchool</div>
    </header>
    <h1>$escapedHeadline</h1>
    <p class="subtitle">
      Przygotowaliśmy dla Państwa szkoły jazdy w mieście <strong>$escapedCity</strong> gotowy pakiet startowy na <strong>${bundle.monthlyStudents} kursantów miesięcznie</strong>. Od dziś mogą Państwo rozdawać własne, brandowane kody PRO i wystawiać automatyczne protokoły egzaminu wewnętrznego zgodne z wymogami Starostwa.
    </p>
    <div class="kpi-grid">
      <div class="kpi">
        <div class="kpi-label">Obecny koszt kodów (~25 zł/os.)</div>
        <div class="kpi-value">${bundle.savingsVsTraditional.formattedCompetitorAnnual}</div>
      </div>
      <div class="kpi">
        <div class="kpi-label">Abonament Szkoły OSK (bez limitu)</div>
        <div class="kpi-value">${bundle.savingsVsTraditional.formattedOurAnnual}</div>
      </div>
      <div class="kpi success">
        <div class="kpi-label">Czysta oszczędność roczna</div>
        <div class="kpi-value">${OskB2bSavingsQuote.formatPlnNumber(bundle.savingsVsTraditional.annualSavingsPln)} zł / rok</div>
      </div>
    </div>
    <div class="cobrand-box">
      <div class="cobrand-title">Podgląd Co-Brandingu w aplikacji kursanta</div>
      <div class="cobrand-header">
        <span>🎓 $escapedSchool ($escapedCity)</span>
        <span>🟢 Przepustka do Auta • PRO</span>
      </div>
    </div>
    <table>
      <thead>
        <tr>
          <th>Możliwość platformy</th>
          <th>Tradycyjne kody</th>
          <th>Nauka Jazdy OSK</th>
        </tr>
      </thead>
      <tbody>
        $comparisonHtml
      </tbody>
    </table>
    <div class="gift-box">
      <strong>🎁 Na stronie 2 znajdą Państwo 10 gotowych, aktywnych kodów PRO (8+2 kart QR)</strong> dla pierwszych 10 kursantów szkoły <strong>$escapedSchool</strong>. Prosimy rozdać je jeszcze dziś na sali wykładowej i sprawdzić opinie kursantów!
    </div>
  </section>

  <section class="a4-page">
    <header class="top-bar">
      <div class="brand">$escapedSchool ($escapedCity) — KARTY STARTOWE PRO</div>
      <div class="badge">STRONA 2/2 • ARKUSZ 8+2 (10 KODÓW QR)</div>
    </header>
    <div class="cards-grid">
      $cardsHtml
    </div>
  </section>
  $autoPrintScript
</body>
</html>''';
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

/// Ekran Generatora Spersonalizowanej Oferty Handlowej A4 z 10 Działającymi Kodami
/// dla konkretnej Szkoły Jazdy (narzędzie B2B do spotkań na żywo i maili).
class OskSalesProposalGeneratorScreen extends StatefulWidget {
  final String initialSchoolName;
  final String initialCity;
  final int initialMonthlyStudents;
  final String? existingSchoolId;
  final OskVoucherService? voucherService;
  final FirebaseFunctions? functions;
  @visibleForTesting
  final Future<Map<String, dynamic>> Function(
    String functionName,
    Map<String, dynamic> parameters,
  )? callOverride;

  const OskSalesProposalGeneratorScreen({
    super.key,
    this.initialSchoolName = '',
    this.initialCity = '',
    this.initialMonthlyStudents = 40,
    this.existingSchoolId,
    this.voucherService,
    this.functions,
    @visibleForTesting this.callOverride,
  });

  @override
  State<OskSalesProposalGeneratorScreen> createState() =>
      _OskSalesProposalGeneratorScreenState();
}

class _OskSalesProposalGeneratorScreenState
    extends State<OskSalesProposalGeneratorScreen> {
  late final TextEditingController _schoolNameController;
  late final TextEditingController _cityController;
  late final TextEditingController _studentsController;
  late final TextEditingController _nipController;
  late final TextEditingController _registryController;
  late final TextEditingController _emailController;
  final FocusNode _keyboardFocusNode = FocusNode();

  OskSalesProposalBundle? _bundle;
  int _selectedPageIndex = 0;
  bool _isGenerating = false;
  String? _formError;

  @override
  void initState() {
    super.initState();
    _schoolNameController =
        TextEditingController(text: widget.initialSchoolName);
    _cityController = TextEditingController(text: widget.initialCity);
    _studentsController =
        TextEditingController(text: widget.initialMonthlyStudents.toString());
    _nipController = TextEditingController();
    _registryController = TextEditingController();
    _emailController = TextEditingController();
    if (widget.initialSchoolName.trim().isNotEmpty &&
        !FirebaseBootstrap.isAvailable &&
        widget.callOverride == null) {
      _bundle = OskSalesProposalGeneratorService.generateBundle(
        schoolName: widget.initialSchoolName,
        city: widget.initialCity,
        monthlyStudents: widget.initialMonthlyStudents,
      );
    }
  }

  @override
  void dispose() {
    _schoolNameController.dispose();
    _cityController.dispose();
    _studentsController.dispose();
    _nipController.dispose();
    _registryController.dispose();
    _emailController.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  int _parseStudentsCount() {
    final int? parsed = int.tryParse(_studentsController.text.trim());
    return (parsed ?? 40).clamp(10, 200);
  }

  Future<void> _regenerateBundle() async {
    if (_isGenerating) return;
    final String cleanSchoolName = _schoolNameController.text.trim();
    if (cleanSchoolName.length < 2) {
      setState(() {
        _formError = 'Podaj pełną nazwę docelowej szkoły jazdy OSK (min. 2 znaki).';
      });
      return;
    }

    final int students = _parseStudentsCount();
    final bool useServer =
        FirebaseBootstrap.isAvailable || widget.callOverride != null;
    if (!useServer) {
      setState(() {
        _formError = null;
        _bundle = OskSalesProposalGeneratorService.generateBundle(
          schoolName: cleanSchoolName,
          city: _cityController.text,
          monthlyStudents: students,
          registryNumber: _registryController.text,
        );
      });
      return;
    }

    setState(() {
      _isGenerating = true;
      _formError = null;
    });
    try {
      final OskSalesProposalBundle issued =
          await OskSalesProposalGeneratorService.issueStarterProposalOnline(
        schoolName: cleanSchoolName,
        city: _cityController.text,
        monthlyStudents: students,
        existingSchoolId: widget.existingSchoolId,
        nip: _nipController.text,
        registryNumber: _registryController.text,
        billingEmail: _emailController.text,
        voucherService: widget.voucherService,
        functions: widget.functions,
        callOverride: widget.callOverride,
      );
      if (!mounted) return;
      setState(() {
        _bundle = issued;
        _isGenerating = false;
      });
    } on ArgumentError catch (error) {
      if (!mounted) return;
      final String message =
          error.message?.toString() ?? 'Uzupełnij wymagane dane B2B szkoły OSK.';
      setState(() {
        _formError = message;
        _isGenerating = false;
      });
    } on OskVoucherCloudException catch (error) {
      if (!mounted) return;
      setState(() {
        _formError = error.messagePl;
        _isGenerating = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _formError =
            'Nie udało się wygenerować 10 kodów startowych na serwerze Firebase.';
        _isGenerating = false;
      });
    }
  }

  void _selectPage(int index) {
    final int clamped = index.clamp(0, 1);
    if (clamped != _selectedPageIndex) {
      setState(() => _selectedPageIndex = clamped);
    }
  }

  Future<void> _copyPrintableHtml() async {
    final OskSalesProposalBundle? bundle = _bundle;
    if (bundle == null) return;
    final String html =
        OskSalesProposalGeneratorService.buildPrintable2PageA4Html(bundle);
    await Clipboard.setData(ClipboardData(text: html));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Skopiowano 2-stronicową ofertę A4 (HTML/SVG) dla ${bundle.schoolName} z 10 kodami QR.',
        ),
      ),
    );
  }

  Future<void> _copyAllTenCodes() async {
    final OskSalesProposalBundle? bundle = _bundle;
    if (bundle == null) return;
    final String joined = bundle.codes.join('\n');
    await Clipboard.setData(ClipboardData(text: joined));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Skopiowano 10 działających kodów PRO (${bundle.normalizedSchoolId}) do schowka.',
        ),
      ),
    );
  }

  void _openPrintPreviewSheet() {
    final OskSalesProposalBundle? bundle = _bundle;
    if (bundle == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => OskVoucherPrintPreviewScreen(
          school: bundle.schoolProfile,
          records: bundle.starterVouchers,
        ),
      ),
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final LogicalKeyboardKey key = event.logicalKey;
    if (key == LogicalKeyboardKey.digit1 ||
        key == LogicalKeyboardKey.arrowLeft) {
      _selectPage(0);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit2 ||
        key == LogicalKeyboardKey.arrowRight) {
      _selectPage(1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Duration animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 200);
    final double width = MediaQuery.sizeOf(context).width;
    final bool isDesktop = width >= 1024;

    return Focus(
      focusNode: _keyboardFocusNode,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          title: const Text('Generator Oferty Handlowej A4 (OSK)'),
          backgroundColor: colors.card,
          foregroundColor: colors.textPrimary,
          elevation: 0,
          actions: <Widget>[
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                key: const Key('proposal_copy_codes_button'),
                onPressed: _bundle == null ? null : _copyAllTenCodes,
                icon: const Icon(Icons.vpn_key_outlined, size: 18),
                label: const Text('Kopiuj 10 kodów'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.icon(
                key: const Key('proposal_copy_html_button'),
                onPressed: _bundle == null ? null : _copyPrintableHtml,
                icon: const Icon(Icons.print_outlined, size: 18),
                label: const Text('Kopiuj Pakiet A4 (HTML)'),
              ),
            ),
          ],
        ),
        body: isDesktop
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: 360,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: _buildControlPanel(colors),
                    ),
                  ),
                  VerticalDivider(width: 1, color: colors.border),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: _buildA4PreviewArea(colors, animDuration),
                    ),
                  ),
                ],
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildControlPanel(colors),
                    const SizedBox(height: 16),
                    _buildA4PreviewArea(colors, animDuration),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildControlPanel(AppColorExtension colors) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.auto_awesome, color: colors.primary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '3 dane wejściowe → Pakiet A4 w 2 s',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Wpisz dane szkoły przed spotkaniem lub mailem, aby wygenerować 2-stronicową ofertę z 10 działającymi kodami PRO.',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            key: const Key('proposal_school_name_input'),
            controller: _schoolNameController,
            decoration: const InputDecoration(
              labelText: '1. Nazwa docelowej szkoły jazdy',
              hintText: 'np. OSK Twoja Szkoła Jazdy',
              prefixIcon: Icon(Icons.directions_car_outlined),
              border: OutlineInputBorder(),
            ),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('proposal_city_input'),
            controller: _cityController,
            decoration: const InputDecoration(
              labelText: '2. Miasto',
              hintText: 'np. Kraków',
              prefixIcon: Icon(Icons.location_city_outlined),
              border: OutlineInputBorder(),
            ),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('proposal_students_input'),
            controller: _studentsController,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
            ],
            decoration: const InputDecoration(
              labelText: '3. Szacowana liczba kursantów / mies.',
              hintText: 'np. 40',
              prefixIcon: Icon(Icons.groups_outlined),
              suffixText: 'kursantów',
              border: OutlineInputBorder(),
            ),
          ),
          if ((widget.existingSchoolId ?? '').trim().isEmpty &&
              (FirebaseBootstrap.isAvailable ||
                  widget.callOverride != null)) ...<Widget>[
            const SizedBox(height: 14),
            TextField(
              key: const Key('proposal_nip_input'),
              controller: _nipController,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
              ],
              decoration: const InputDecoration(
                labelText: '4. NIP szkoły (do zamówienia startowego)',
                hintText: '10 cyfr NIP',
                prefixIcon: Icon(Icons.receipt_long_outlined),
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('proposal_registry_input'),
              controller: _registryController,
              decoration: const InputDecoration(
                labelText: '5. Numer ewidencyjny OSK (Starostwo)',
                hintText: 'np. 01231261',
                prefixIcon: Icon(Icons.verified_outlined),
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('proposal_email_input'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: '6. E-mail szkoły (rozliczenia B2B)',
                hintText: 'np. biuro@twojaszkola.pl',
                prefixIcon: Icon(Icons.email_outlined),
                border: OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <int>[20, 40, 60, 100].map((int count) {
              return ActionChip(
                label: Text('$count/mies.'),
                onPressed: () {
                  _studentsController.text = count.toString();
                  if (_schoolNameController.text.trim().isNotEmpty) {
                    _regenerateBundle();
                  }
                },
              );
            }).toList(),
          ),
          if (_formError != null) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              key: const Key('proposal_form_error_banner'),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.errorSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colors.error),
              ),
              child: Text(
                _formError!,
                style: AppTypography.bodySmall.copyWith(color: colors.error),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Semantics(
            button: true,
            label: 'Generuj Pakiet A4 i 10 Kodów PRO',
            child: SizedBox(
              height: 48,
              child: FilledButton.icon(
                key: const Key('proposal_generate_button'),
                onPressed: _isGenerating ? null : _regenerateBundle,
                icon: _isGenerating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.bolt),
                label: Text(
                  _isGenerating
                      ? 'Wydawanie kodów na serwerze...'
                      : 'Generuj Pakiet A4 + 10 Kodów PRO',
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('proposal_open_cards_preview_button'),
            onPressed: _bundle == null ? null : _openPrintPreviewSheet,
            icon: const Icon(Icons.qr_code_2),
            label: const Text('Otwórz osobny podgląd kart QR'),
          ),
          if (_bundle != null) ...<Widget>[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Wygenerowany profil szkoły:',
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_bundle!.schoolName} (${_bundle!.city})',
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'ID szkoły: ${_bundle!.normalizedSchoolId} • ${_bundle!.starterVouchers.length} kodów B90',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildA4PreviewArea(
    AppColorExtension colors,
    Duration animDuration,
  ) {
    final OskSalesProposalBundle? bundle = _bundle;
    if (bundle == null) {
      return Container(
        key: const Key('proposal_empty_state_card'),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Icon(
              Icons.description_outlined,
              size: 44,
              color: colors.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'Brak wygenerowanej oferty A4',
              style: AppTypography.titleMedium.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Wpisz nazwę docelowej szkoły jazdy OSK oraz miasto w formularzu po lewej stronie, aby wygenerować 2-stronicową ofertę A4 i 10 kodów startowych PRO.',
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            SegmentedButton<int>(
              key: const Key('proposal_page_switcher'),
              segments: const <ButtonSegment<int>>[
                ButtonSegment<int>(
                  value: 0,
                  icon: Icon(Icons.description_outlined),
                  label: Text('Strona 1: List i Oszczędności'),
                ),
                ButtonSegment<int>(
                  value: 1,
                  icon: Icon(Icons.qr_code_2),
                  label: Text('Strona 2: 10 Kart QR (8+2)'),
                ),
              ],
              selected: <int>{_selectedPageIndex},
              onSelectionChanged: (Set<int> selection) {
                if (selection.isNotEmpty) {
                  _selectPage(selection.first);
                }
              },
            ),
            Text(
              'Skróty: [1] / [2] lub ← / →',
              style: AppTypography.labelSmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: animDuration,
          child: _selectedPageIndex == 0
              ? _buildPage1CoverLetter(colors, bundle)
              : _buildPage2QrCardsSheet(colors, bundle),
        ),
      ],
    );
  }

  Widget _buildPage1CoverLetter(
    AppColorExtension colors,
    OskSalesProposalBundle bundle,
  ) {
    final OskB2bSavingsQuote quote = bundle.savingsVsTraditional;
    return Container(
      key: const Key('proposal_page_1_card'),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'NAUKA JAZDY OSK PRO • PAKIET A4',
                style: AppTypography.labelLarge.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'STRONA 1/2',
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            bundle.proposalHeadline,
            key: const Key('proposal_page_1_headline'),
            style: AppTypography.headlineSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Wyliczenie rocznych oszczędności dla ${bundle.monthlyStudents} kursantów miesięcznie oraz podgląd Co-Brandingu z nazwą Państwa szkoły jazdy w nagłówku aplikacji.',
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool wide = constraints.maxWidth >= 620;
              final List<Widget> kpis = <Widget>[
                _buildKpiBox(
                  colors: colors,
                  label: 'Tradycyjne kody (~25 zł/os.)',
                  value: quote.formattedCompetitorAnnual,
                ),
                _buildKpiBox(
                  colors: colors,
                  label: 'Abonament Szkoły (bez limitu)',
                  value: quote.formattedOurAnnual,
                ),
                _buildKpiBox(
                  colors: colors,
                  label: 'Roczna oszczędność OSK',
                  value:
                      '${OskB2bSavingsQuote.formatPlnNumber(quote.annualSavingsPln)} zł / rok',
                  isHighlighted: true,
                ),
              ];
              if (wide) {
                return Row(
                  children: <Widget>[
                    Expanded(child: kpis[0]),
                    const SizedBox(width: 12),
                    Expanded(child: kpis[1]),
                    const SizedBox(width: 12),
                    Expanded(child: kpis[2]),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  kpis[0],
                  const SizedBox(height: 10),
                  kpis[1],
                  const SizedBox(height: 10),
                  kpis[2],
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          Container(
            key: const Key('proposal_cobranding_preview'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.primary, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'PODGLĄD CO-BRANDINGU W APLIKACJI KURSANTA',
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '${bundle.schoolName} (${bundle.city})',
                          style: AppTypography.titleSmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Przepustka do Auta • PRO',
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Porównanie funkcji (Stan prawny 2026)',
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              children: OskSalesProposalGeneratorService.comparisonRows
                  .map((OskProposalComparisonRow row) {
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: colors.border),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        flex: 3,
                        child: Text(
                          row.feature,
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          row.traditionalValue,
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          row.ourPlatformValue,
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.success,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiBox({
    required AppColorExtension colors,
    required String label,
    required String value,
    bool isHighlighted = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isHighlighted ? colors.successSurface : colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isHighlighted ? colors.success : colors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.titleLarge.copyWith(
              color: isHighlighted ? colors.success : colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPage2QrCardsSheet(
    AppColorExtension colors,
    OskSalesProposalBundle bundle,
  ) {
    return Container(
      key: const Key('proposal_page_2_card'),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  'Arkusz 10 Darmowych Kart Startowych QR (8+2) — ${bundle.schoolName}',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'STRONA 2/2 • 10 KODÓW',
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Wszystkie 10 kodów są gotowe do aktywacji na sali wykładowej jeszcze dziś.',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final int columns = constraints.maxWidth >= 680 ? 2 : 1;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: bundle.starterVouchers.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 148,
                ),
                itemBuilder: (BuildContext context, int index) {
                  final OskAdminVoucherRecord record =
                      bundle.starterVouchers[index];
                  return _buildStarterQrCard(colors, bundle, record, index);
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStarterQrCard(
    AppColorExtension colors,
    OskSalesProposalBundle bundle,
    OskAdminVoucherRecord record,
    int index,
  ) {
    return Container(
      key: Key('proposal_starter_card_$index'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  '✂ Karta #${index + 1} • ${bundle.schoolName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colors.primary),
                  ),
                  child: SelectableText(
                    record.code,
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                Text(
                  'Darmowy PRO 90 dni (Kat. B) • Wpisz w „Mam kod ze szkoły jazdy”',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 84,
            height: 84,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colors.border),
            ),
            child: CustomPaint(
              painter: OskQrCodePainter(
                matrix: OskQrMatrix.fromText(record.code),
                foregroundColor: const Color(0xFF0F172A),
                backgroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
