import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Hasło słownika terminologii kodeksu drogowego PL/EN -> UA.
class TrafficTermEntry {
  final String pl;
  final String en;
  final String uk;

  const TrafficTermEntry({
    required this.pl,
    required this.en,
    required this.uk,
  });
}

/// Słownik terminologii kodeksu drogowego PL/EN -> UA zgodny z PoRD 2026 i ПДР.
const List<TrafficTermEntry> kTrafficTerminologyDictionary = <TrafficTermEntry>[
  TrafficTermEntry(
    pl: 'obszar zabudowany',
    en: 'built-up area',
    uk: 'населений пункт',
  ),
  TrafficTermEntry(
    pl: 'droga z pierwszeństwem',
    en: 'priority road',
    uk: 'головна дорога',
  ),
  TrafficTermEntry(
    pl: 'ustąpić pierwszeństwa',
    en: 'give way',
    uk: 'дати дорогу',
  ),
  TrafficTermEntry(
    pl: 'skrzyżowanie równorzędne',
    en: 'uncontrolled intersection',
    uk: 'перехрестя рівнозначних доріг',
  ),
  TrafficTermEntry(
    pl: 'strefa zamieszkania',
    en: 'residential zone',
    uk: 'житлова зона',
  ),
  TrafficTermEntry(
    pl: 'autostrada',
    en: 'motorway',
    uk: 'автомагістраль',
  ),
  TrafficTermEntry(
    pl: 'droga ekspresowa',
    en: 'expressway',
    uk: 'дорога для автомобілів',
  ),
  TrafficTermEntry(
    pl: 'przejście dla pieszych',
    en: 'pedestrian crossing',
    uk: 'пішохідний перехід',
  ),
  TrafficTermEntry(
    pl: 'tramwaj',
    en: 'tram',
    uk: 'трамвай',
  ),
  TrafficTermEntry(
    pl: 'przejazd kolejowy',
    en: 'level crossing',
    uk: 'залізничний переїзд',
  ),
  TrafficTermEntry(
    pl: 'rondo',
    en: 'roundabout',
    uk: 'перехрестя з круговим рухом',
  ),
  TrafficTermEntry(
    pl: 'pas ruchu',
    en: 'traffic lane',
    uk: 'смуга руху',
  ),
  TrafficTermEntry(
    pl: 'pobocze',
    en: 'hard shoulder',
    uk: 'узбіччя',
  ),
  TrafficTermEntry(
    pl: 'chodnik',
    en: 'pavement',
    uk: 'тротуар',
  ),
  TrafficTermEntry(
    pl: 'droga dla rowerów',
    en: 'cycle track',
    uk: 'велосипедна доріжка',
  ),
  TrafficTermEntry(
    pl: 'wyprzedzanie',
    en: 'overtaking',
    uk: 'обгін',
  ),
  TrafficTermEntry(
    pl: 'omijanie',
    en: 'passing',
    uk: 'об\'їзд',
  ),
  TrafficTermEntry(
    pl: 'wymijanie',
    en: 'passing oncoming vehicle',
    uk: 'зустрічний роз\'їзд',
  ),
  TrafficTermEntry(
    pl: 'zawracanie',
    en: 'making a U-turn',
    uk: 'розворот',
  ),
  TrafficTermEntry(
    pl: 'cofanie',
    en: 'reversing',
    uk: 'рух заднім ходом',
  ),
  TrafficTermEntry(
    pl: 'zatrzymanie pojazdu',
    en: 'stopping a vehicle',
    uk: 'зупинка транспортного засобу',
  ),
  TrafficTermEntry(
    pl: 'postój pojazdu',
    en: 'parking a vehicle',
    uk: 'стоянка транспортного засобу',
  ),
  TrafficTermEntry(
    pl: 'światła mijania',
    en: 'dipped-beam headlights',
    uk: 'ближнє світло фар',
  ),
  TrafficTermEntry(
    pl: 'światła drogowe',
    en: 'main-beam headlights',
    uk: 'дальнє світло фар',
  ),
  TrafficTermEntry(
    pl: 'światła pozycyjne',
    en: 'position lights',
    uk: 'габаритні вогні',
  ),
  TrafficTermEntry(
    pl: 'światła przeciwmgłowe',
    en: 'fog lights',
    uk: 'протитуманні фари',
  ),
  TrafficTermEntry(
    pl: 'światła awaryjne',
    en: 'hazard warning lights',
    uk: 'аварійна світлова сигналізація',
  ),
  TrafficTermEntry(
    pl: 'kierunkowskaz',
    en: 'direction indicator',
    uk: 'покажчик повороту',
  ),
  TrafficTermEntry(
    pl: 'pojazd uprzywilejowany',
    en: 'emergency vehicle',
    uk: 'транспортний засіб із спеціальним сигналом',
  ),
  TrafficTermEntry(
    pl: 'dopuszczalna masa całkowita',
    en: 'maximum authorised mass',
    uk: 'дозволена максимальна маса',
  ),
  TrafficTermEntry(
    pl: 'samochód ciężarowy',
    en: 'lorry',
    uk: 'вантажний автомобіль',
  ),
  TrafficTermEntry(
    pl: 'samochód osobowy',
    en: 'passenger car',
    uk: 'легковий автомобіль',
  ),
  TrafficTermEntry(
    pl: 'ciągnik rolniczy',
    en: 'agricultural tractor',
    uk: 'сільськогосподарський трактор',
  ),
  TrafficTermEntry(
    pl: 'motocykl',
    en: 'motorcycle',
    uk: 'мотоцикл',
  ),
  TrafficTermEntry(
    pl: 'motorower',
    en: 'moped',
    uk: 'мопед',
  ),
  TrafficTermEntry(
    pl: 'przyczepa',
    en: 'trailer',
    uk: 'причіп',
  ),
  TrafficTermEntry(
    pl: 'tachograf',
    en: 'tachograph',
    uk: 'тахограф',
  ),
  TrafficTermEntry(
    pl: 'pierwsza pomoc',
    en: 'first aid',
    uk: 'перша домедична допомога',
  ),
  TrafficTermEntry(
    pl: 'resuscytacja krążeniowo-oddechowa',
    en: 'cardiopulmonary resuscitation',
    uk: 'серцево-легенева реанімація',
  ),
  TrafficTermEntry(
    pl: 'trójkąt ostrzegawczy',
    en: 'warning triangle',
    uk: 'знак аварійної зупинки',
  ),
  TrafficTermEntry(
    pl: 'gaśnica',
    en: 'fire extinguisher',
    uk: 'вогнегасник',
  ),
  TrafficTermEntry(
    pl: 'kamizelka odblaskowa',
    en: 'reflective vest',
    uk: 'світловідбиваючий жилет',
  ),
  TrafficTermEntry(
    pl: 'pasy bezpieczeństwa',
    en: 'seat belts',
    uk: 'ремені безпеки',
  ),
  TrafficTermEntry(
    pl: 'dowód rejestracyjny',
    en: 'registration certificate',
    uk: 'свідоцтво про реєстрацію транспортного засобу',
  ),
  TrafficTermEntry(
    pl: 'prawo jazdy',
    en: 'driving licence',
    uk: 'посвідчення водія',
  ),
  TrafficTermEntry(
    pl: 'ubezpieczenie OC',
    en: 'third-party liability insurance',
    uk: 'обов\'язкове страхування цивільно-правової відповідальності (ОСЦПВ)',
  ),
];

/// Korekty terminologiczne wykonywane po tłumaczeniu maszynowym, aby zachować
/// oficjalną terminologię kodeksu drogowego (ПДР / PoRD).
final List<(RegExp pattern, String replacement)> _ukrainianTerminologyFixes =
    <(RegExp, String)>[
  (RegExp(r'\bзабудован(а|ій|ої|у|ою)\s+територ(ія|ії|ію|ією)\b',
      caseSensitive: false), 'населений пункт'),
  (RegExp(r'\bзабудован(ому|ий)\s+район(і|у|)\b', caseSensitive: false),
      'населений пункт'),
  (RegExp(r'\bпоступитися\s+першістю\b', caseSensitive: false),
      'дати дорогу'),
  (RegExp(r'\bпоступатися\s+першістю\b', caseSensitive: false),
      'давати дорогу'),
  (RegExp(r'\bшвидкісн(а|ій|ої|у)\s+дорог(а|и|і|у)\b', caseSensitive: false),
      'дорога для автомобілів'),
  (RegExp(r'\bекспрес-дорог(а|и|і|у)\b', caseSensitive: false),
      'дорога для автомобілів'),
  (RegExp(r'\bрівнозначн(е|ого|ому)\s+перехрест(я|ю|і)\b',
      caseSensitive: false), 'перехрестя рівнозначних доріг'),
  (RegExp(r'\bперехрест(я|і)\s+рівноправних\s+доріг\b',
      caseSensitive: false), 'перехрестя рівнозначних доріг'),
  (RegExp(r'\bзона\s+проживання\b', caseSensitive: false), 'житлова зона'),
  (RegExp(r'\bу\s+зоні\s+проживання\b', caseSensitive: false),
      'у житловій зоні'),
  (RegExp(r'\bдорога\s+з\s+першістю\b', caseSensitive: false),
      'головна дорога'),
  (RegExp(r'\bсвітильник(а|и|ів)\s+ближнього\s+світла\b',
      caseSensitive: false), 'ближнє світло фар'),
];

/// Parsuje plik CSV z separatorem `;`, obsługując pola w cudzysłowach.
List<List<String>> _parseSemicolonCsv(String content) {
  final rows = <List<String>>[];
  final currentRow = <String>[];
  final field = StringBuffer();
  var inQuotes = false;

  for (var i = 0; i < content.length; i++) {
    final ch = content[i];
    if (ch == '"') {
      if (inQuotes && i + 1 < content.length && content[i + 1] == '"') {
        field.write('"');
        i++;
      } else {
        inQuotes = !inQuotes;
      }
      continue;
    }

    if (ch == ';' && !inQuotes) {
      currentRow.add(field.toString());
      field.clear();
      continue;
    }

    if ((ch == '\n' || ch == '\r') && !inQuotes) {
      if (ch == '\r' && i + 1 < content.length && content[i + 1] == '\n') {
        i++;
      }
      currentRow.add(field.toString());
      field.clear();
      if (currentRow.any((cell) => cell.isNotEmpty)) {
        rows.add(List<String>.from(currentRow));
      }
      currentRow.clear();
      continue;
    }

    field.write(ch);
  }

  if (field.isNotEmpty || currentRow.isNotEmpty) {
    currentRow.add(field.toString());
    if (currentRow.any((cell) => cell.isNotEmpty)) {
      rows.add(currentRow);
    }
  }

  return rows;
}

String _sanitizeField(String value) {
  if (!value.contains('\n') && !value.contains('\r')) {
    return value.trim();
  }
  return value.replaceAll(RegExp(r'\s*[\r\n]+\s*'), ' ').trim();
}

String _encodeCsvCell(String value) {
  final needsQuotes = value.contains(';') ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r');
  if (!needsQuotes) {
    return value;
  }
  final escaped = value.replaceAll('"', '""');
  return '"$escaped"';
}

String _encodeCsvRow(List<String> row) => row.map(_encodeCsvCell).join(';');

String _applyTerminologyPostProcessing(String rawUk, String plSource) {
  var result = _sanitizeField(rawUk);
  for (final (pattern, replacement) in _ukrainianTerminologyFixes) {
    result = result.replaceAll(pattern, replacement);
  }

  // Zachowaj wielką literę na początku, jeśli źródło zaczyna się wielką literą.
  if (plSource.isNotEmpty &&
      plSource[0].toUpperCase() == plSource[0] &&
      plSource[0].toLowerCase() != plSource[0] &&
      result.isNotEmpty) {
    result = result[0].toUpperCase() + result.substring(1);
  }

  // Zachowaj końcowy znak zapytania lub kropkę spójnie ze źródłem.
  if (plSource.endsWith('?') && !result.endsWith('?')) {
    result = '${result.replaceAll(RegExp(r'[.]+$'), '')}?';
  }
  return result;
}

String _dictionaryFallbackTranslate(String plText, String enText) {
  var translated = plText;
  for (final entry in kTrafficTerminologyDictionary) {
    translated = translated.replaceAll(
      RegExp(RegExp.escape(entry.pl), caseSensitive: false),
      entry.uk,
    );
  }
  if (translated == plText && enText.isNotEmpty) {
    translated = enText;
    for (final entry in kTrafficTerminologyDictionary) {
      translated = translated.replaceAll(
        RegExp(RegExp.escape(entry.en), caseSensitive: false),
        entry.uk,
      );
    }
  }
  return translated;
}

Future<String> _translateTextViaEndpoint(
  HttpClient client,
  String text, {
  String sourceLang = 'pl',
}) async {
  final uri = Uri.https(
    'translate.googleapis.com',
    '/translate_a/single',
    <String, String>{
      'client': 'gtx',
      'sl': sourceLang,
      'tl': 'uk',
      'dt': 't',
      'q': text,
    },
  );

  for (var attempt = 0; attempt < 3; attempt++) {
    try {
      final request = await client.getUrl(uri);
      request.headers.set('User-Agent', 'Mozilla/5.0');
      final response = await request.close().timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final decoded = jsonDecode(body);
        if (decoded is List && decoded.isNotEmpty && decoded[0] is List) {
          final buffer = StringBuffer();
          for (final part in decoded[0] as List<dynamic>) {
            if (part is List && part.isNotEmpty && part[0] is String) {
              buffer.write(part[0] as String);
            }
          }
          final candidate = buffer.toString().trim();
          if (candidate.isNotEmpty) {
            return candidate;
          }
        }
      }
    } catch (_) {
      await Future<void>.delayed(Duration(milliseconds: 300 * (attempt + 1)));
    }
  }
  return '';
}

Future<void> main(List<String> args) async {
  final offlineOnly = args.contains('--offline');
  final mainFile = File('assets/DANE1.csv');
  if (!mainFile.existsSync()) {
    stderr.writeln('Błąd: nie znaleziono assets/DANE1.csv.');
    exit(1);
  }

  final cacheFile = File('tool/data/ua_translation_cache.json');
  final Map<String, String> cache = <String, String>{};
  if (cacheFile.existsSync()) {
    final rawCache = jsonDecode(cacheFile.readAsStringSync());
    if (rawCache is Map) {
      for (final entry in rawCache.entries) {
        final key = entry.key.toString();
        final value = entry.value.toString().trim();
        if (value.isNotEmpty) {
          cache[key] = value;
        }
      }
    }
  }

  final rows = _parseSemicolonCsv(mainFile.readAsStringSync());
  if (rows.length <= 1) {
    stderr.writeln('Błąd: pusty plik assets/DANE1.csv.');
    exit(1);
  }

  final header = rows.first;
  final dataRows = rows.sublist(1);

  // Zbuduj pamięć tłumaczeń (Translation Memory) z istniejących 2052 wierszy.
  for (final row in dataRows) {
    if (row.length < 25) continue;
    final plQ = _sanitizeField(row[2]);
    final ukQ = _sanitizeField(row[21]);
    if (plQ.isNotEmpty && ukQ.isNotEmpty) {
      cache.putIfAbsent(plQ, () => ukQ);
    }
    final correct = _sanitizeField(row[6]);
    if (correct != 'Tak' && correct != 'Nie') {
      for (final pair in const <(int, int)>[(3, 22), (4, 23), (5, 24)]) {
        final plA = _sanitizeField(row[pair.$1]);
        final ukA = _sanitizeField(row[pair.$2]);
        if (plA.isNotEmpty && ukA.isNotEmpty) {
          cache.putIfAbsent(plA, () => ukA);
        }
      }
    }
  }

  // Zbierz wszystkie unikalne brakujące teksty (PL -> EN).
  final Map<String, String> missingTextsPlToEn = <String, String>{};
  for (final row in dataRows) {
    while (row.length < header.length) {
      row.add('');
    }
    final plQ = _sanitizeField(row[2]);
    final enQ = _sanitizeField(row[13]);
    final ukQ = _sanitizeField(row[21]);
    if (plQ.isNotEmpty && ukQ.isEmpty && !cache.containsKey(plQ)) {
      missingTextsPlToEn[plQ] = enQ;
    }

    final correct = _sanitizeField(row[6]);
    if (correct != 'Tak' && correct != 'Nie') {
      for (final triple in const <(int, int, int)>[
        (3, 14, 22),
        (4, 15, 23),
        (5, 16, 24),
      ]) {
        final plA = _sanitizeField(row[triple.$1]);
        final enA = _sanitizeField(row[triple.$2]);
        final ukA = _sanitizeField(row[triple.$3]);
        if (plA.isNotEmpty && ukA.isEmpty && !cache.containsKey(plA)) {
          missingTextsPlToEn[plA] = enA;
        }
      }
    }
  }

  stdout.writeln(
    'Wykryto ${missingTextsPlToEn.length} unikalnych tekstów do przetłumaczenia na [UA] '
    '(cache zawiera ${cache.length} wpisów).',
  );

  if (missingTextsPlToEn.isNotEmpty) {
    final entries = missingTextsPlToEn.entries.toList();
    if (!offlineOnly) {
      final client = HttpClient();
      const concurrency = 12;
      var processed = 0;

      for (var i = 0; i < entries.length; i += concurrency) {
        final chunk = entries.sublist(
          i,
          i + concurrency > entries.length ? entries.length : i + concurrency,
        );
        await Future.wait(chunk.map((entry) async {
          final pl = entry.key;
          final en = entry.value;
          var rawUk = await _translateTextViaEndpoint(client, pl, sourceLang: 'pl');
          if (rawUk.isEmpty && en.isNotEmpty) {
            rawUk = await _translateTextViaEndpoint(client, en, sourceLang: 'en');
          }
          if (rawUk.isEmpty) {
            rawUk = _dictionaryFallbackTranslate(pl, en);
          }
          cache[pl] = _applyTerminologyPostProcessing(rawUk, pl);
        }));
        processed += chunk.length;
        if (processed % 120 == 0 || processed == entries.length) {
          stdout.writeln('Przetłumaczono $processed / ${entries.length} tekstów...');
          cacheFile.parent.createSync(recursive: true);
          cacheFile.writeAsStringSync(
            const JsonEncoder.withIndent('  ').convert(cache),
          );
        }
      }
      client.close(force: true);
    } else {
      for (final entry in entries) {
        final fallback = _dictionaryFallbackTranslate(entry.key, entry.value);
        cache[entry.key] = _applyTerminologyPostProcessing(fallback, entry.key);
      }
    }

    cacheFile.parent.createSync(recursive: true);
    cacheFile.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(cache),
    );
  }

  var filledQuestions = 0;
  var filledAnswers = 0;

  for (final row in dataRows) {
    final plQ = _sanitizeField(row[2]);
    if (_sanitizeField(row[21]).isEmpty && plQ.isNotEmpty) {
      final translatedQ = cache[plQ] ??
          _applyTerminologyPostProcessing(
            _dictionaryFallbackTranslate(plQ, _sanitizeField(row[13])),
            plQ,
          );
      row[21] = translatedQ;
      filledQuestions++;
    }

    final correct = _sanitizeField(row[6]);
    if (correct != 'Tak' && correct != 'Nie') {
      for (final triple in const <(int, int, int)>[
        (3, 14, 22),
        (4, 15, 23),
        (5, 16, 24),
      ]) {
        final plA = _sanitizeField(row[triple.$1]);
        if (_sanitizeField(row[triple.$3]).isEmpty && plA.isNotEmpty) {
          final translatedA = cache[plA] ??
              _applyTerminologyPostProcessing(
                _dictionaryFallbackTranslate(
                  plA,
                  _sanitizeField(row[triple.$2]),
                ),
                plA,
              );
          row[triple.$3] = translatedA;
          filledAnswers++;
        }
      }
    }
  }

  final outBuffer = StringBuffer()..writeln(_encodeCsvRow(header));
  for (final row in dataRows) {
    outBuffer.writeln(_encodeCsvRow(row.map(_sanitizeField).toList()));
  }
  mainFile.writeAsStringSync(outBuffer.toString());

  stdout.writeln(
    'Zaktualizowano assets/DANE1.csv: uzupełniono $filledQuestions pytań [UA] '
    'oraz $filledAnswers odpowiedzi A/B/C [UA].',
  );

  // Re-synchronizacja plików działowych assets/pogrupowaneBazy/1..22.csv.
  stdout.writeln('Re-synchronizacja assets/pogrupowaneBazy/1..22.csv...');
  final rebuildResult = Process.runSync(
    'dart',
    <String>['run', 'tool/rebuild_thematic_csvs.dart'],
  );
  stdout.write(rebuildResult.stdout);
  if (rebuildResult.exitCode != 0) {
    stderr.write(rebuildResult.stderr);
    exit(rebuildResult.exitCode);
  }
}
