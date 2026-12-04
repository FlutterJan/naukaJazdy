import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/services/platform_legal_config_service.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Rodzaje problemów zgłaszanych przez kursanta do konkretnego pytania egzaminacyjnego.
enum QuestionIssueType {
  videoNotLoading('Film się nie ładuje'),
  translationError('Błąd w tłumaczeniu'),
  outdatedLaw('Nieaktualny przepis'),
  unclearExplanation('Niejasne wyjaśnienie');

  final String labelKey;

  const QuestionIssueType(this.labelKey);

  static QuestionIssueType fromName(String? raw) {
    for (final issue in values) {
      if (issue.name == raw) return issue;
    }
    return QuestionIssueType.unclearExplanation;
  }
}

/// Pełny ładunek diagnostyczny zgłoszenia uwagi do pytania.
@immutable
class QuestionDiagnosticPayload {
  final int questionId;
  final QuestionIssueType issueType;
  final String licenseCategory;
  final String thematicCategory;
  final String languageCode;
  final String? mediaFileName;
  final String appVersion;
  final String? comment;
  final DateTime createdAt;

  const QuestionDiagnosticPayload({
    required this.questionId,
    required this.issueType,
    required this.licenseCategory,
    required this.thematicCategory,
    required this.languageCode,
    this.mediaFileName,
    this.appVersion = QuestionReportService.defaultAppVersion,
    this.comment,
    required this.createdAt,
  });

  String toDiagnosticText() {
    final String trimmedComment = comment?.trim() ?? '';
    final String trimmedMedia = mediaFileName?.trim() ?? '';
    final StringBuffer buffer = StringBuffer()
      ..writeln('Pytanie: #$questionId')
      ..writeln('Problem: ${T.t(issueType.labelKey)} (${issueType.labelKey})')
      ..writeln('Wersja aplikacji: $appVersion')
      ..writeln('Kategoria: $licenseCategory')
      ..writeln(
        'Dział: ${thematicCategory.trim().isEmpty ? "-" : thematicCategory}',
      )
      ..writeln('Język: $languageCode');
    if (trimmedMedia.isNotEmpty) {
      buffer.writeln('Plik multimedialny: $trimmedMedia');
    }
    if (trimmedComment.isNotEmpty) {
      buffer.writeln('Uwagi użytkownika: $trimmedComment');
    }
    buffer.write('Data: ${createdAt.toIso8601String()}');
    return buffer.toString();
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'questionId': questionId,
        'issueType': issueType.name,
        'issueLabel': issueType.labelKey,
        'licenseCategory': licenseCategory,
        'thematicCategory': thematicCategory,
        'languageCode': languageCode,
        if (mediaFileName != null && mediaFileName!.trim().isNotEmpty)
          'mediaFileName': mediaFileName!.trim(),
        'appVersion': appVersion,
        if (comment != null && comment!.trim().isNotEmpty)
          'comment': comment!.trim(),
        'createdAt': createdAt.toIso8601String(),
      };
}

/// Wynik operacji zapisania/wysłania zgłoszenia.
@immutable
class QuestionReportDispatchResult {
  final bool savedLocally;
  final bool sentViaEmail;
  final bool sentViaWebhook;
  final String diagnosticText;

  const QuestionReportDispatchResult({
    required this.savedLocally,
    required this.sentViaEmail,
    required this.sentViaWebhook,
    required this.diagnosticText,
  });
}

/// Abstrakcja wysyłki zgłoszenia (mailto / webhook) dla testowalności i niezawodności offline.
abstract class QuestionReportTransport {
  Future<bool> launchMailto(Uri mailtoUri);

  Future<bool> postWebhook(Uri webhookUri, Map<String, dynamic> body);
}

class DefaultQuestionReportTransport implements QuestionReportTransport {
  final http.Client _httpClient;

  DefaultQuestionReportTransport([http.Client? client])
      : _httpClient = client ?? http.Client();

  @override
  Future<bool> launchMailto(Uri mailtoUri) async {
    if (PlatformEnv.isFlutterTest) {
      return false;
    }
    try {
      return await launchUrl(
        mailtoUri,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> postWebhook(Uri webhookUri, Map<String, dynamic> body) async {
    if (PlatformEnv.isFlutterTest) {
      return false;
    }
    try {
      final response = await _httpClient
          .post(
            webhookUri,
            headers: const <String, String>{
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 6));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }
}

/// Serwis zapisujący i wysyłający zgłoszenia uwag do pytań (`#ID`, wersja aplikacji, kategoria).
class QuestionReportService {
  static const String keySavedReports = 'question_issue_reports_v1';
  static const String supportEmail = '';
  static const String defaultAppVersion = '2.0.0+1';
  static const int maxStoredReports = 100;

  static final QuestionReportService instance =
      QuestionReportService._internal();

  factory QuestionReportService() => instance;

  QuestionReportService._internal();

  @visibleForTesting
  QuestionReportService.detached({
    QuestionReportTransport? transport,
    Uri? webhookUri,
  })  : _transportOverride = transport,
        _webhookUriOverride = webhookUri;

  QuestionReportTransport? _transportOverride;
  Uri? _webhookUriOverride;
  SharedPreferences? _prefs;

  QuestionReportTransport get _transport =>
      _transportOverride ?? DefaultQuestionReportTransport();

  /// Buduje bezpieczny link `mailto:` z kodowaniem procentowym (`%20` zamiast `+`).
  Uri buildMailtoUri(
    QuestionDiagnosticPayload payload, {
    String? recipientEmail,
  }) {
    final String effectiveRecipient = (recipientEmail ??
            PlatformLegalConfigService.instance.current.supportEmail)
        .trim();
    final String subject =
        'Zgłoszenie pytania #${payload.questionId} (${payload.licenseCategory})';
    final String body = payload.toDiagnosticText();
    final String encodedSubject = Uri.encodeComponent(subject);
    final String encodedBody = Uri.encodeComponent(body);
    return Uri.parse(
      'mailto:$effectiveRecipient?subject=$encodedSubject&body=$encodedBody',
    );
  }

  /// Zapisuje zgłoszenie lokalnie w `SharedPreferences` i próbuje wysłać przez e-mail / webhook.
  Future<QuestionReportDispatchResult> submitReport(
    QuestionDiagnosticPayload payload, {
    SharedPreferences? prefs,
    Uri? webhookUri,
    bool tryEmail = true,
  }) async {
    final SharedPreferences targetPrefs =
        prefs ?? _prefs ?? await SharedPreferences.getInstance();
    _prefs = targetPrefs;

    final List<Map<String, dynamic>> current =
        await getSavedReports(prefs: targetPrefs);
    final List<Map<String, dynamic>> updated = <Map<String, dynamic>>[
      ...current,
      payload.toJson(),
    ];
    if (updated.length > maxStoredReports) {
      updated.removeRange(0, updated.length - maxStoredReports);
    }
    await targetPrefs.setString(keySavedReports, jsonEncode(updated));

    final Uri? effectiveWebhook = webhookUri ?? _webhookUriOverride;
    bool sentViaWebhook = false;
    if (effectiveWebhook != null) {
      sentViaWebhook = await _transport.postWebhook(
        effectiveWebhook,
        payload.toJson(),
      );
    }

    // Jeśli Firestore jest dostępny, zapisz również zgłoszenie w kolekcji question_reports
    try {
      final FirebaseFirestore? firestore = FirebaseBootstrap.firestoreOrNull;
      if (firestore != null) {
        await firestore.collection('question_reports').add(<String, dynamic>{
          ...payload.toJson(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (_) {
      // Ignorujemy błędy zapisu do chmury w trybie offline
    }

    bool sentViaEmail = false;
    if (tryEmail) {
      sentViaEmail = await _transport.launchMailto(buildMailtoUri(payload));
    }

    return QuestionReportDispatchResult(
      savedLocally: true,
      sentViaEmail: sentViaEmail,
      sentViaWebhook: sentViaWebhook,
      diagnosticText: payload.toDiagnosticText(),
    );
  }

  /// Zwraca lokalnie zapisaną listę zgłoszeń uwag do pytań.
  Future<List<Map<String, dynamic>>> getSavedReports({
    SharedPreferences? prefs,
  }) async {
    final SharedPreferences targetPrefs =
        prefs ?? _prefs ?? await SharedPreferences.getInstance();
    _prefs = targetPrefs;
    final String? raw = targetPrefs.getString(keySavedReports);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(growable: false);
      }
    } catch (_) {}
    return <Map<String, dynamic>>[];
  }

  @visibleForTesting
  void configureForTest({
    QuestionReportTransport? transport,
    Uri? webhookUri,
    SharedPreferences? prefs,
  }) {
    _transportOverride = transport;
    _webhookUriOverride = webhookUri;
    _prefs = prefs;
  }

  @visibleForTesting
  void resetForTest() {
    _transportOverride = null;
    _webhookUriOverride = null;
    _prefs = null;
  }
}
