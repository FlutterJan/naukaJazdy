import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

typedef ExplanationTranslatorFn = Future<String> Function(
  String textPl,
  String targetLangCode,
);

/// Serwis tłumaczenia wyjaśnień pytań egzaminacyjnych (`explanationPl`) na EN / DE / UK
/// z cache'owaniem w pamięci RAM i `SharedPreferences` oraz bezpiecznym fallbackiem offline.
abstract final class ExplanationTranslatorService {
  static final Map<String, String> _memoryCache = <String, String>{};
  static ExplanationTranslatorFn? _overrideTranslator;

  static String _cacheKey(String textPl, String langCode) =>
      '${langCode.trim().toLowerCase()}:$textPl';

  static String _prefsKey(String textPl, String langCode) =>
      'exp_tr_${langCode.trim().toLowerCase()}_${textPl.hashCode}';

  /// Zwraca natychmiast zbuforowane tłumaczenie z RAM lub `null`, jeśli brak w cache'u.
  static String? getCached(String textPl, String targetLangCode) {
    final normalizedLang = _normalizeLang(targetLangCode);
    if (normalizedLang == 'pl' || textPl.trim().isEmpty) {
      return textPl;
    }
    return _memoryCache[_cacheKey(textPl, normalizedLang)];
  }

  /// Pozwala wstrzyknąć niestandardowy translator na potrzeby testów.
  @visibleForTesting
  static void setTestTranslator(ExplanationTranslatorFn? translator) {
    _overrideTranslator = translator;
  }

  /// Czyści cache w pamięci RAM (głównie w testach jednostkowych).
  @visibleForTesting
  static void clearMemoryCache() {
    _memoryCache.clear();
  }

  static String _normalizeLang(String langCode) {
    final code = langCode.trim().toLowerCase();
    return switch (code) {
      'en' || 'eng' => 'en',
      'de' || 'ger' => 'de',
      'uk' || 'ukr' || 'ua' => 'uk',
      _ => 'pl',
    };
  }

  /// Tłumaczy [textPl] na wskazany język [targetLangCode] (`'pl'`, `'en'`, `'de'`, `'uk'`).
  ///
  /// W trybie offline lub przy błędzie sieci bezpiecznie zwraca oryginalny [textPl].
  static Future<String> translate(
    String textPl,
    String targetLangCode, {
    http.Client? httpClient,
  }) async {
    final trimmed = textPl.trim();
    final lang = _normalizeLang(targetLangCode);
    if (trimmed.isEmpty || lang == 'pl') {
      return textPl;
    }

    final memKey = _cacheKey(trimmed, lang);
    final memCached = _memoryCache[memKey];
    if (memCached != null && memCached.isNotEmpty) {
      return memCached;
    }

    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      final diskCached = prefs.getString(_prefsKey(trimmed, lang));
      if (diskCached != null && diskCached.isNotEmpty) {
        _memoryCache[memKey] = diskCached;
        return diskCached;
      }
    } catch (_) {
      // Brak dostępu do SharedPreferences nie blokuje tłumaczenia.
    }

    if (_overrideTranslator != null) {
      try {
        final translated = (await _overrideTranslator!(trimmed, lang)).trim();
        if (translated.isNotEmpty) {
          _memoryCache[memKey] = translated;
          await _persistToPrefs(prefs, trimmed, lang, translated);
          return translated;
        }
      } catch (_) {
        return textPl;
      }
    }

    final ownsClient = httpClient == null;
    final client = httpClient ?? http.Client();
    try {
      final uri = Uri.https('api.mymemory.translated.net', '/get', {
        'q': trimmed,
        'langpair': 'pl|$lang',
      });
      final response =
          await client.get(uri).timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final responseData = decoded['responseData'];
          if (responseData is Map<String, dynamic>) {
            final rawTranslated =
                (responseData['translatedText'] as String?)?.trim() ?? '';
            if (rawTranslated.isNotEmpty &&
                !rawTranslated.toUpperCase().startsWith('MYMEMORY WARNING:')) {
              _memoryCache[memKey] = rawTranslated;
              await _persistToPrefs(prefs, trimmed, lang, rawTranslated);
              return rawTranslated;
            }
          }
        }
      }
    } catch (_) {
      // Bezpieczny fallback do tekstu polskiego w trybie offline.
    } finally {
      if (ownsClient) {
        client.close();
      }
    }

    return textPl;
  }

  static Future<void> _persistToPrefs(
    SharedPreferences? prefs,
    String textPl,
    String lang,
    String translated,
  ) async {
    if (prefs == null) return;
    try {
      await prefs.setString(_prefsKey(textPl, lang), translated);
    } catch (_) {}
  }
}

