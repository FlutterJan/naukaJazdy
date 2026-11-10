import 'dart:collection';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// Poziom zdarzenia zapisywanego w lokalnym buforze diagnostycznym [AppLogger].
enum AppLogLevel {
  info('INFO'),
  warning('WARN'),
  error('ERROR'),
  fatal('FATAL');

  final String label;

  const AppLogLevel(this.label);
}

/// Pojedynczy, zanonimizowany wpis zdarzenia lub błędu w pamięci podręcznej [AppLogger].
@immutable
class AppLogEntry {
  final DateTime timestamp;
  final AppLogLevel level;
  final String tag;
  final String message;
  final String? stackPreview;

  const AppLogEntry({
    required this.timestamp,
    required this.level,
    required this.tag,
    required this.message,
    this.stackPreview,
  });

  String formatLine() {
    final String ts = timestamp.toUtc().toIso8601String();
    final String base = '[$ts] [${level.label}] [$tag] $message';
    if (stackPreview == null || stackPreview!.isEmpty) {
      return base;
    }
    return '$base\n  Stack: $stackPreview';
  }
}

/// Lekki bufor kołowy przechowujący w pamięci ostatnie [maxEntries] (200) zdarzeń
/// oraz błędów aplikacji **bez jakichkolwiek danych osobowych (PII)**.
class AppLogger {
  static const int maxEntries = 200;

  static final RegExp _emailPattern = RegExp(
    r'[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}',
  );
  static final RegExp _bearerPattern = RegExp(
    r'Bearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );
  static final RegExp _googleKeyPattern = RegExp(r'AIza[0-9A-Za-z_\-]{20,}');
  static final RegExp _phonePattern = RegExp(
    r'(?<!\d)(?:\+?\d[\d\s\-]{7,}\d)(?!\d)',
  );

  static final AppLogger instance = AppLogger._internal();

  factory AppLogger() => instance;

  AppLogger._internal();

  @visibleForTesting
  AppLogger.detached({DateTime Function()? nowProvider})
      : _nowProvider = nowProvider;

  DateTime Function()? _nowProvider;
  final ListQueue<AppLogEntry> _entries = ListQueue<AppLogEntry>();

  DateTime _now() => _nowProvider?.call() ?? DateTime.now();

  /// Niemodyfikowalna migawka bufora (od najstarszego do najnowszego wpisu).
  List<AppLogEntry> get entries => List<AppLogEntry>.unmodifiable(_entries);

  int get length => _entries.length;

  /// Zapisuje informacyjne zdarzenie diagnostyczne.
  void info(String tag, String message) {
    _append(
      level: AppLogLevel.info,
      tag: tag,
      message: message,
    );
  }

  /// Zapisuje ostrzeżenie diagnostyczne.
  void warning(String tag, String message, {Object? error}) {
    final String combined = error == null ? message : '$message ($error)';
    _append(
      level: AppLogLevel.warning,
      tag: tag,
      message: combined,
    );
  }

  /// Zapisuje błąd aplikacji (np. z `FlutterError.onError`).
  void error(
    String tag,
    Object error, {
    StackTrace? stackTrace,
    String? message,
  }) {
    final String resolvedMsg =
        (message != null && message.trim().isNotEmpty)
            ? '$message: $error'
            : error.toString();
    _append(
      level: AppLogLevel.error,
      tag: tag,
      message: resolvedMsg,
      stackTrace: stackTrace,
    );
  }

  /// Zapisuje krytyczny, nieprzechwycony wyjątek platformowy lub asynchroniczny.
  void fatal(
    String tag,
    Object error, {
    StackTrace? stackTrace,
    String? message,
  }) {
    final String resolvedMsg =
        (message != null && message.trim().isNotEmpty)
            ? '$message: $error'
            : error.toString();
    _append(
      level: AppLogLevel.fatal,
      tag: tag,
      message: resolvedMsg,
      stackTrace: stackTrace,
    );
  }

  /// Usuwa z tekstu potencjalne dane wrażliwe (adresy e-mail, telefony, klucze API, tokeny).
  static String sanitizeText(String raw) {
    String sanitized = raw.trim();
    if (sanitized.isEmpty) return '';
    sanitized = sanitized.replaceAll(_emailPattern, '[EMAIL]');
    sanitized = sanitized.replaceAll(_bearerPattern, 'Bearer [REDACTED]');
    sanitized = sanitized.replaceAll(_googleKeyPattern, '[API_KEY]');
    sanitized = sanitized.replaceAllMapped(_phonePattern, (Match match) {
      final String candidate = match.group(0)!;
      final int digitCount = candidate.replaceAll(RegExp(r'\D'), '').length;
      return digitCount >= 9 ? '[PHONE]' : candidate;
    });
    if (sanitized.length > 600) {
      sanitized = '${sanitized.substring(0, 600)}…';
    }
    return sanitized;
  }

  static String? _formatCompactStack(StackTrace? stackTrace) {
    if (stackTrace == null) return null;
    final lines = stackTrace
        .toString()
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .take(5)
        .map(sanitizeText)
        .toList(growable: false);
    if (lines.isEmpty) return null;
    return lines.join(' | ');
  }

  void _append({
    required AppLogLevel level,
    required String tag,
    required String message,
    StackTrace? stackTrace,
  }) {
    final String cleanTag = tag.trim().isEmpty ? 'App' : sanitizeText(tag);
    final String cleanMessage = sanitizeText(message);
    if (cleanMessage.isEmpty) return;

    if (_entries.length >= maxEntries) {
      _entries.removeFirst();
    }
    _entries.addLast(
      AppLogEntry(
        timestamp: _now(),
        level: level,
        tag: cleanTag,
        message: cleanMessage,
        stackPreview: _formatCompactStack(stackTrace),
      ),
    );
  }

  /// Generuje anonimowy raport diagnostyczny (ostatnie maks. 200 logów + kontekst techniczny).
  String buildDiagnosticReport({
    String appVersion = '1.0.0+1',
    String licenseCategory = 'B',
    String languageCode = 'pl',
    bool notificationsEnabled = false,
    bool isOffline = false,
    String? extraTechnicalSummary,
  }) {
    final String osName = kIsWeb ? 'web' : Platform.operatingSystem;
    final String osVersion = kIsWeb ? 'browser' : Platform.operatingSystemVersion;
    final StringBuffer sb = StringBuffer()
      ..writeln('=== Nauka Jazdy / Prawko PRO 2026 — Raport Diagnostyczny ===')
      ..writeln('Wygenerowano (UTC): ${_now().toUtc().toIso8601String()}')
      ..writeln('Wersja aplikacji: $appVersion')
      ..writeln('Platforma: $osName ($osVersion)')
      ..writeln('Kategoria: $licenseCategory | Język: $languageCode')
      ..writeln(
        'Powiadomienia: ${notificationsEnabled ? "ON" : "OFF"} | Sieć: ${isOffline ? "OFFLINE" : "ONLINE"}',
      );
    if (extraTechnicalSummary != null && extraTechnicalSummary.trim().isNotEmpty) {
      sb.writeln('Stan techniczny: ${sanitizeText(extraTechnicalSummary)}');
    }
    sb.writeln('Liczba wpisów: ${_entries.length} / $maxEntries');
    sb.writeln('--- Ostatnie zdarzenia i błędy ---');
    if (_entries.isEmpty) {
      sb.writeln('(brak zarejestrowanych błędów ani zdarzeń)');
    } else {
      for (final entry in _entries) {
        sb.writeln(entry.formatLine());
      }
    }
    return sb.toString().trimRight();
  }

  void clear() {
    _entries.clear();
  }

  @visibleForTesting
  void configureForTest({DateTime Function()? nowProvider}) {
    _nowProvider = nowProvider;
  }

  @visibleForTesting
  void resetForTest() {
    _nowProvider = null;
    _entries.clear();
  }
}
