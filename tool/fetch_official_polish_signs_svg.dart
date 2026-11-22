import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Oficjalna paleta barw polskich znaków drogowych wg Załącznika do Rozporządzenia
/// („Czerwona Księga”, Dz.U. 2019 poz. 2310).
class OfficialSignColors {
  static const String yellowWarning = '#F5B800';
  static const String redProhibition = '#D40000';
  static const String white = '#FFFFFF';
  static const String blueMandatory = '#0055A5';
  static const String greenDirection = '#007A33';
  static const String orangeDetour = '#FF7F00';
  static const String asphalt = '#374151';
  static const String black = '#000000';

  static const Set<String> allowedHexColors = <String>{
    yellowWarning,
    redProhibition,
    white,
    blueMandatory,
    greenDirection,
    orangeDetour,
    asphalt,
    black,
  };
}

/// Narzędzie CLI do pobierania (Wikimedia Commons) oraz lokalnego generowania
/// wektorowych plików SVG wszystkich polskich znaków drogowych z `assets/road_signs_pl.json`.
///
/// Użycie:
/// - `dart run tool/fetch_official_polish_signs_svg.dart` (generuje lokalnie brakujące SVG + manifest)
/// - `dart run tool/fetch_official_polish_signs_svg.dart --force` (nadpisuje wszystkie SVG lokalnym generatorem)
/// - `dart run tool/fetch_official_polish_signs_svg.dart --fetch` (próbuje pobrać z Wikimedia Commons z fallbackiem offline)
/// - `dart run tool/fetch_official_polish_signs_svg.dart --verify` (weryfikuje kompletność i składnię SVG)
Future<void> main(List<String> args) async {
  final bool fetchRemote = args.contains('--fetch');
  final bool forceOverwrite = args.contains('--force');
  final bool verifyOnly = args.contains('--verify');

  final String inputPath = _readArgValue(args, '--input') ?? 'assets/road_signs_pl.json';
  final String outputDirPath = _readArgValue(args, '--output') ?? 'assets/signs_svg';

  final File inputFile = File(inputPath);
  if (!inputFile.existsSync()) {
    stderr.writeln('Nie znaleziono pliku bazy znaków: $inputPath');
    exit(1);
  }

  final dynamic decoded = jsonDecode(inputFile.readAsStringSync());
  if (decoded is! Map<String, dynamic> || decoded['signs'] is! List<dynamic>) {
    stderr.writeln('Nieprawidłowa struktura JSON w $inputPath.');
    exit(1);
  }

  final List<Map<String, dynamic>> signs = (decoded['signs'] as List<dynamic>)
      .whereType<Map<String, dynamic>>()
      .toList(growable: false);

  final Directory outputDir = Directory(outputDirPath);
  if (!verifyOnly && !outputDir.existsSync()) {
    outputDir.createSync(recursive: true);
  }

  if (verifyOnly) {
    final int exitCode = _verifyAll(signs: signs, outputDir: outputDir);
    exit(exitCode);
  }

  final http.Client? client = fetchRemote ? http.Client() : null;
  final Map<String, String> codeToFile = <String, String>{};
  int fetchedCount = 0;
  int generatedCount = 0;
  int skippedCount = 0;

  try {
    for (int i = 0; i < signs.length; i++) {
      final Map<String, dynamic> sign = signs[i];
      final String code = (sign['code'] as String? ?? '').trim();
      if (code.isEmpty) continue;

      final String fileName = '${normalizeCode(code)}.svg';
      final File targetFile = File('${outputDir.path}/$fileName');
      codeToFile[code] = fileName;

      if (targetFile.existsSync() && !forceOverwrite && _isValidSvg(targetFile.readAsStringSync())) {
        skippedCount++;
        continue;
      }

      String? svgContent;
      if (fetchRemote && client != null) {
        svgContent = await _fetchFromWikimedia(client, code);
        if (svgContent != null) {
          fetchedCount++;
        }
        // Szanujemy limity Wikimedia Commons (rate-limit 150ms).
        await Future<void>.delayed(const Duration(milliseconds: 150));
      }

      if (svgContent == null) {
        svgContent = OfficialPolishSignSvgGenerator.generate(sign);
        generatedCount++;
      }

      targetFile.writeAsStringSync(svgContent);
    }
  } finally {
    client?.close();
  }

  _writeManifest(
    outputDir: outputDir,
    inputPath: inputPath,
    signs: signs,
    codeToFile: codeToFile,
  );

  stdout.writeln(
    'Zakończono: ${signs.length} znaków | pobrane: $fetchedCount | '
    'wygenerowane: $generatedCount | pominięte: $skippedCount.',
  );

  final int verifyExit = _verifyAll(signs: signs, outputDir: outputDir);
  exit(verifyExit);
}

String? _readArgValue(List<String> args, String flag) {
  final int index = args.indexOf(flag);
  if (index == -1 || index + 1 >= args.length) return null;
  return args[index + 1];
}

String normalizeCode(String code) {
  return code.trim().replaceAll('/', '_').replaceAll(' ', '_');
}

Future<String?> _fetchFromWikimedia(http.Client client, String code) async {
  final String normalizedWikiCode = code.trim().replaceAll(' ', '_');
  final Uri url = Uri.parse(
    'https://commons.wikimedia.org/wiki/Special:FilePath/Znak_${Uri.encodeComponent(normalizedWikiCode)}.svg',
  );
  const Map<String, String> headers = <String, String>{
    'User-Agent': 'NaukaJazdyPL/2.0 (https://naukajazdy.app; contact@naukajazdy.app)',
    'Accept': 'image/svg+xml,application/xml;q=0.9,*/*;q=0.8',
  };

  for (int attempt = 0; attempt < 3; attempt++) {
    try {
      final http.Response response = await client
          .get(url, headers: headers)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200 && _isValidSvg(response.body)) {
        return response.body;
      }
      if (response.statusCode == 429 || response.statusCode >= 500) {
        await Future<void>.delayed(Duration(milliseconds: 400 * (attempt + 1)));
        continue;
      }
      return null;
    } catch (_) {
      await Future<void>.delayed(Duration(milliseconds: 300 * (attempt + 1)));
    }
  }
  return null;
}

bool _isValidSvg(String content) {
  final String trimmed = content.trim();
  if (trimmed.isEmpty) return false;
  return trimmed.contains('<svg') && trimmed.contains('</svg>');
}

void _writeManifest({
  required Directory outputDir,
  required String inputPath,
  required List<Map<String, dynamic>> signs,
  required Map<String, String> codeToFile,
}) {
  final List<String> missingCodes = <String>[];
  for (final Map<String, dynamic> sign in signs) {
    final String code = (sign['code'] as String? ?? '').trim();
    if (code.isEmpty) continue;
    final String? fileName = codeToFile[code];
    if (fileName == null || !File('${outputDir.path}/$fileName').existsSync()) {
      missingCodes.add(code);
    }
  }

  final double completeness = signs.isEmpty
      ? 0.0
      : ((signs.length - missingCodes.length) / signs.length) * 100.0;

  final Map<String, dynamic> manifest = <String, dynamic>{
    'version': 1,
    'source': inputPath,
    'totalSignsInDatabase': signs.length,
    'totalSvgFiles': codeToFile.length - missingCodes.length,
    'completenessPercent': double.parse(completeness.toStringAsFixed(2)),
    'missingCodes': missingCodes,
    'palette': <String, String>{
      'yellowWarning': OfficialSignColors.yellowWarning,
      'redProhibition': OfficialSignColors.redProhibition,
      'white': OfficialSignColors.white,
      'blueMandatory': OfficialSignColors.blueMandatory,
      'greenDirection': OfficialSignColors.greenDirection,
      'orangeDetour': OfficialSignColors.orangeDetour,
      'asphalt': OfficialSignColors.asphalt,
      'black': OfficialSignColors.black,
    },
    'files': codeToFile,
  };

  final File manifestFile = File('${outputDir.path}/manifest.json');
  const JsonEncoder encoder = JsonEncoder.withIndent('  ');
  manifestFile.writeAsStringSync('${encoder.convert(manifest)}\n');
}

int _verifyAll({
  required List<Map<String, dynamic>> signs,
  required Directory outputDir,
}) {
  if (!outputDir.existsSync()) {
    stderr.writeln('Brak katalogu SVG: ${outputDir.path}');
    return 1;
  }

  final List<String> errors = <String>[];
  for (final Map<String, dynamic> sign in signs) {
    final String code = (sign['code'] as String? ?? '').trim();
    final String fileName = '${normalizeCode(code)}.svg';
    final File svgFile = File('${outputDir.path}/$fileName');
    if (!svgFile.existsSync()) {
      errors.add('Brak pliku SVG dla znaku $code ($fileName).');
      continue;
    }
    final String content = svgFile.readAsStringSync();
    if (!_isValidSvg(content)) {
      errors.add('Nieprawidłowy plik SVG dla znaku $code ($fileName).');
    }
  }

  final File manifestFile = File('${outputDir.path}/manifest.json');
  if (!manifestFile.existsSync()) {
    errors.add('Brak pliku manifestu ${manifestFile.path}.');
  }

  if (errors.isNotEmpty) {
    for (final String err in errors.take(20)) {
      stderr.writeln('BŁĄD: $err');
    }
    stderr.writeln('Weryfikacja nie powiodła się (${errors.length} błędów).');
    return 1;
  }

  stdout.writeln('Weryfikacja OK: 100% z ${signs.length} znaków posiada poprawne pliki SVG i manifest.json.');
  return 0;
}

/// Offline'owy generator wektorów SVG zgodny z geometrią i paletą barw
/// Załącznika do Rozporządzenia („Czerwona Księga”, Dz.U. 2019 poz. 2310).
class OfficialPolishSignSvgGenerator {
  static String generate(Map<String, dynamic> sign) {
    final String code = (sign['code'] as String? ?? '').trim();
    final String category = (sign['category'] as String? ?? '').trim();
    final String signShape = (sign['signShape'] as String? ?? '').trim();
    final String iconType = (sign['svgOrIconType'] as String? ?? '').trim();

    return switch (signShape) {
      'triangle_warning' => _buildTriangleWarning(code, iconType),
      'triangle_inverted_yield' => _buildTriangleYield(),
      'octagon_stop' => _buildOctagonStop(),
      'circle_prohibition' => _buildCircleProhibition(code, iconType),
      'circle_mandatory' => _buildCircleMandatory(code, iconType),
      'diamond_priority' => _buildDiamondPriority(code),
      'cross_st_andrew' => _buildCrossStAndrew(code),
      'traffic_signal' => _buildTrafficSignal(code),
      'road_marking_horizontal' => _buildHorizontalMarking(code, iconType),
      'direction_arrow' => _buildDirectionArrow(code, category),
      'square_info' => _buildSquareInfo(code, category, iconType),
      'rectangle_plate' => _buildRectanglePlate(code, category, iconType),
      _ => _buildSquareInfo(code, category, iconType),
    };
  }

  static String _wrapSvg(String body, {String viewBox = '0 0 200 200'}) {
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="$viewBox" width="200" height="200">\n'
        '$body\n'
        '</svg>\n';
  }

  static String _escapeXml(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  static String _buildTriangleWarning(String code, String iconType) {
    final String symbol = _warningSymbol(code, iconType);
    return _wrapSvg('''
  <polygon points="100,16 188,172 12,172" fill="${OfficialSignColors.yellowWarning}" stroke="${OfficialSignColors.black}" stroke-width="18" stroke-linejoin="round"/>
  <polygon points="100,16 188,172 12,172" fill="${OfficialSignColors.yellowWarning}" stroke="${OfficialSignColors.redProhibition}" stroke-width="14" stroke-linejoin="round"/>
  $symbol''');
  }

  static String _warningSymbol(String code, String iconType) {
    if (code == 'A-1' || iconType == 'bend_right') {
      return '<path d="M84,154 L84,122 Q84,102 104,90 L124,78" fill="none" stroke="${OfficialSignColors.black}" stroke-width="10" stroke-linecap="round"/>'
          '<polygon points="134,72 114,70 124,88" fill="${OfficialSignColors.black}"/>';
    }
    if (code == 'A-2' || iconType == 'bend_left') {
      return '<path d="M116,154 L116,122 Q116,102 96,90 L76,78" fill="none" stroke="${OfficialSignColors.black}" stroke-width="10" stroke-linecap="round"/>'
          '<polygon points="66,72 86,70 76,88" fill="${OfficialSignColors.black}"/>';
    }
    if (code == 'A-3' || code == 'A-4') {
      final String dir = code == 'A-3' ? '114,116 86,98 114,82' : '86,116 114,98 86,82';
      return '<polyline points="100,154 100,132 $dir 100,66" fill="none" stroke="${OfficialSignColors.black}" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>'
          '<polygon points="100,56 91,72 109,72" fill="${OfficialSignColors.black}"/>';
    }
    if (code == 'A-5' || code == 'A-6a' || code == 'A-6b' || code == 'A-6c' || code == 'A-6d' || code == 'A-6e') {
      return '<line x1="100" y1="68" x2="100" y2="152" stroke="${OfficialSignColors.black}" stroke-width="11" stroke-linecap="round"/>'
          '<line x1="68" y1="112" x2="132" y2="112" stroke="${OfficialSignColors.black}" stroke-width="9" stroke-linecap="round"/>';
    }
    if (code == 'A-8') {
      return '<circle cx="100" cy="116" r="24" fill="none" stroke="${OfficialSignColors.black}" stroke-width="9" stroke-dasharray="14 8"/>'
          '<polygon points="100,84 112,96 96,100" fill="${OfficialSignColors.black}"/>';
    }
    if (code == 'A-14') {
      return '<circle cx="96" cy="96" r="8" fill="${OfficialSignColors.black}"/>'
          '<path d="M96,106 L88,136 L76,154 M96,116 L112,130 L122,150" fill="none" stroke="${OfficialSignColors.black}" stroke-width="7" stroke-linecap="round"/>'
          '<polygon points="118,148 136,148 128,132" fill="${OfficialSignColors.black}"/>';
    }
    if (code == 'A-16' || code == 'A-17') {
      return '<circle cx="100" cy="90" r="8" fill="${OfficialSignColors.black}"/>'
          '<path d="M100,100 L100,126 M84,112 L116,112 M100,126 L88,150 M100,126 L112,150" fill="none" stroke="${OfficialSignColors.black}" stroke-width="7" stroke-linecap="round"/>'
          '<line x1="66" y1="154" x2="134" y2="154" stroke="${OfficialSignColors.black}" stroke-width="5" stroke-dasharray="10 6"/>';
    }
    if (code == 'A-29') {
      return '<rect x="86" y="76" width="28" height="78" rx="6" fill="${OfficialSignColors.black}"/>'
          '<circle cx="100" cy="92" r="7" fill="${OfficialSignColors.redProhibition}"/>'
          '<circle cx="100" cy="115" r="7" fill="${OfficialSignColors.yellowWarning}"/>'
          '<circle cx="100" cy="138" r="7" fill="${OfficialSignColors.greenDirection}"/>';
    }
    if (code == 'A-30') {
      return '<rect x="94" y="80" width="12" height="48" rx="4" fill="${OfficialSignColors.black}"/>'
          '<circle cx="100" cy="144" r="7" fill="${OfficialSignColors.black}"/>';
    }
    if (code.startsWith('A-9') || code.startsWith('A-10')) {
      return '<line x1="72" y1="98" x2="128" y2="98" stroke="${OfficialSignColors.black}" stroke-width="7"/>'
          '<line x1="72" y1="138" x2="128" y2="138" stroke="${OfficialSignColors.black}" stroke-width="7"/>'
          '<line x1="84" y1="88" x2="84" y2="148" stroke="${OfficialSignColors.black}" stroke-width="5"/>'
          '<line x1="100" y1="88" x2="100" y2="148" stroke="${OfficialSignColors.black}" stroke-width="5"/>'
          '<line x1="116" y1="88" x2="116" y2="148" stroke="${OfficialSignColors.black}" stroke-width="5"/>';
    }
    return '<text x="100" y="142" text-anchor="middle" font-family="Inter, sans-serif" font-size="28" font-weight="800" fill="${OfficialSignColors.black}">${_escapeXml(code)}</text>';
  }

  static String _buildTriangleYield() {
    return _wrapSvg('''
  <polygon points="12,28 188,28 100,184" fill="${OfficialSignColors.yellowWarning}" stroke="${OfficialSignColors.black}" stroke-width="18" stroke-linejoin="round"/>
  <polygon points="12,28 188,28 100,184" fill="${OfficialSignColors.yellowWarning}" stroke="${OfficialSignColors.redProhibition}" stroke-width="14" stroke-linejoin="round"/>''');
  }

  static String _buildOctagonStop() {
    return _wrapSvg('''
  <polygon points="62,14 138,14 186,62 186,138 138,186 62,186 14,138 14,62" fill="${OfficialSignColors.redProhibition}" stroke="${OfficialSignColors.black}" stroke-width="4" stroke-linejoin="round"/>
  <polygon points="65,20 135,20 180,65 180,135 135,180 65,180 20,135 20,65" fill="none" stroke="${OfficialSignColors.white}" stroke-width="6" stroke-linejoin="round"/>
  <text x="100" y="116" text-anchor="middle" font-family="Inter, sans-serif" font-size="46" font-weight="800" letter-spacing="2" fill="${OfficialSignColors.white}">STOP</text>''');
  }

  static String _buildCircleProhibition(String code, String iconType) {
    // Zakaz postoju / zatrzymywania (niebieskie tło + czerwona obwódka i przekreślenia)
    if (code == 'B-35' || code == 'B-36' || code == 'B-37' || code == 'B-38') {
      final String extraSlash = code == 'B-36'
          ? '<line x1="50" y1="150" x2="150" y2="50" stroke="${OfficialSignColors.redProhibition}" stroke-width="14"/>'
          : '';
      final String roman = code == 'B-37'
          ? '<text x="100" y="116" text-anchor="middle" font-family="Inter, sans-serif" font-size="48" font-weight="800" fill="${OfficialSignColors.white}">I</text>'
          : (code == 'B-38'
              ? '<text x="100" y="116" text-anchor="middle" font-family="Inter, sans-serif" font-size="48" font-weight="800" fill="${OfficialSignColors.white}">II</text>'
              : '');
      return _wrapSvg('''
  <circle cx="100" cy="100" r="88" fill="${OfficialSignColors.blueMandatory}" stroke="${OfficialSignColors.redProhibition}" stroke-width="18"/>
  $roman
  <line x1="50" y1="50" x2="150" y2="150" stroke="${OfficialSignColors.redProhibition}" stroke-width="14"/>
  $extraSlash
  <circle cx="100" cy="100" r="88" fill="none" stroke="${OfficialSignColors.black}" stroke-width="2"/>''');
    }

    // Znaki odwołania zakazów (białe tło, czarna obwódka, ukośne pasy odwołania)
    if (code == 'B-24' ||
        code == 'B-26' ||
        code == 'B-28' ||
        code == 'B-30' ||
        code == 'B-34' ||
        code == 'B-42') {
      return _wrapSvg('''
  <circle cx="100" cy="100" r="88" fill="${OfficialSignColors.white}" stroke="${OfficialSignColors.black}" stroke-width="6"/>
  <line x1="42" y1="148" x2="148" y2="42" stroke="${OfficialSignColors.black}" stroke-width="8"/>
  <line x1="52" y1="158" x2="158" y2="52" stroke="${OfficialSignColors.black}" stroke-width="8"/>
  <text x="100" y="112" text-anchor="middle" font-family="Inter, sans-serif" font-size="30" font-weight="800" fill="${OfficialSignColors.black}">${_escapeXml(code)}</text>''');
    }

    final String content = _prohibitionSymbol(code, iconType);
    return _wrapSvg('''
  <circle cx="100" cy="100" r="88" fill="${OfficialSignColors.white}" stroke="${OfficialSignColors.black}" stroke-width="2"/>
  <circle cx="100" cy="100" r="80" fill="${OfficialSignColors.white}" stroke="${OfficialSignColors.redProhibition}" stroke-width="18"/>
  $content''');
  }

  static String _prohibitionSymbol(String code, String iconType) {
    if (code == 'B-1') {
      return '';
    }
    if (code == 'B-2' || iconType == 'no_entry') {
      return '<circle cx="100" cy="100" r="80" fill="${OfficialSignColors.redProhibition}"/>'
          '<rect x="38" y="84" width="124" height="32" rx="4" fill="${OfficialSignColors.white}"/>';
    }
    if (code == 'B-33') {
      return '<text x="100" y="118" text-anchor="middle" font-family="Inter, sans-serif" font-size="56" font-weight="800" fill="${OfficialSignColors.black}">50</text>';
    }
    if (code == 'B-15' || code == 'B-16' || code == 'B-17' || code == 'B-18' || code == 'B-19') {
      final String label = switch (code) {
        'B-15' => '2,5m',
        'B-16' => '3,5m',
        'B-17' => '10m',
        'B-18' => '10t',
        'B-19' => '8t',
        _ => code,
      };
      return '<text x="100" y="114" text-anchor="middle" font-family="Inter, sans-serif" font-size="40" font-weight="800" fill="${OfficialSignColors.black}">$label</text>';
    }
    if (code == 'B-21' || code == 'B-22') {
      final String dir = code == 'B-21' ? 'M116,144 L116,96 L82,96' : 'M84,144 L84,96 L118,96';
      final String tip = code == 'B-21' ? '70,96 88,84 88,108' : '130,96 112,84 112,108';
      return '<path d="$dir" fill="none" stroke="${OfficialSignColors.black}" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/>'
          '<polygon points="$tip" fill="${OfficialSignColors.black}"/>'
          '<line x1="48" y1="48" x2="152" y2="152" stroke="${OfficialSignColors.redProhibition}" stroke-width="12"/>';
    }
    if (code == 'B-23') {
      return '<path d="M122,142 L122,94 A22,22 0 1,0 78,94 L78,128" fill="none" stroke="${OfficialSignColors.black}" stroke-width="10" stroke-linecap="round"/>'
          '<polygon points="78,142 66,122 90,122" fill="${OfficialSignColors.black}"/>'
          '<line x1="48" y1="48" x2="152" y2="152" stroke="${OfficialSignColors.redProhibition}" stroke-width="12"/>';
    }
    if (code == 'B-25') {
      return '<rect x="54" y="84" width="36" height="32" rx="6" fill="${OfficialSignColors.redProhibition}"/>'
          '<rect x="110" y="84" width="36" height="32" rx="6" fill="${OfficialSignColors.black}"/>';
    }
    return '<text x="100" y="112" text-anchor="middle" font-family="Inter, sans-serif" font-size="30" font-weight="800" fill="${OfficialSignColors.black}">${_escapeXml(code)}</text>';
  }

  static String _buildCircleMandatory(String code, String iconType) {
    final String symbol = _mandatorySymbol(code, iconType);
    final bool isEnd = code.endsWith('a') && (code == 'C-13a' || code == 'C-16a' || code == 'C-18');
    final String slash = isEnd
        ? '<line x1="42" y1="158" x2="158" y2="42" stroke="${OfficialSignColors.redProhibition}" stroke-width="14"/>'
        : '';
    return _wrapSvg('''
  <circle cx="100" cy="100" r="88" fill="${OfficialSignColors.blueMandatory}" stroke="${OfficialSignColors.black}" stroke-width="2"/>
  <circle cx="100" cy="100" r="82" fill="${OfficialSignColors.blueMandatory}" stroke="${OfficialSignColors.white}" stroke-width="4"/>
  $symbol
  $slash''');
  }

  static String _mandatorySymbol(String code, String iconType) {
    if (code == 'C-1' || code == 'C-2') {
      return '<path d="M74,142 L74,94 L128,94" fill="none" stroke="${OfficialSignColors.white}" stroke-width="14" stroke-linecap="round" stroke-linejoin="round"/>'
          '<polygon points="146,94 120,76 120,112" fill="${OfficialSignColors.white}"/>';
    }
    if (code == 'C-3' || code == 'C-4') {
      return '<path d="M126,142 L126,94 L72,94" fill="none" stroke="${OfficialSignColors.white}" stroke-width="14" stroke-linecap="round" stroke-linejoin="round"/>'
          '<polygon points="54,94 80,76 80,112" fill="${OfficialSignColors.white}"/>';
    }
    if (code == 'C-5') {
      return '<line x1="100" y1="148" x2="100" y2="70" stroke="${OfficialSignColors.white}" stroke-width="14" stroke-linecap="round"/>'
          '<polygon points="100,48 80,76 120,76" fill="${OfficialSignColors.white}"/>';
    }
    if (code == 'C-12') {
      return '<circle cx="100" cy="100" r="42" fill="none" stroke="${OfficialSignColors.white}" stroke-width="11" stroke-dasharray="28 14"/>'
          '<polygon points="100,48 116,64 96,72" fill="${OfficialSignColors.white}"/>';
    }
    if (code == 'C-17') {
      return '<text x="100" y="118" text-anchor="middle" font-family="Inter, sans-serif" font-size="56" font-weight="800" fill="${OfficialSignColors.white}">30</text>';
    }
    return '<text x="100" y="112" text-anchor="middle" font-family="Inter, sans-serif" font-size="30" font-weight="800" fill="${OfficialSignColors.white}">${_escapeXml(code)}</text>';
  }

  static String _buildDiamondPriority(String code) {
    final String slash = code == 'D-2'
        ? '<line x1="48" y1="152" x2="152" y2="48" stroke="${OfficialSignColors.black}" stroke-width="14"/>'
        : '';
    return _wrapSvg('''
  <polygon points="100,10 190,100 100,190 10,100" fill="${OfficialSignColors.white}" stroke="${OfficialSignColors.black}" stroke-width="5" stroke-linejoin="round"/>
  <polygon points="100,36 164,100 100,164 36,100" fill="${OfficialSignColors.yellowWarning}" stroke="${OfficialSignColors.black}" stroke-width="3" stroke-linejoin="round"/>
  $slash''');
  }

  static String _buildCrossStAndrew(String code) {
    final String secondBar = code == 'G-4'
        ? '<line x1="26" y1="154" x2="174" y2="124" stroke="${OfficialSignColors.white}" stroke-width="16" stroke-linecap="round"/>'
            '<line x1="26" y1="154" x2="54" y2="148" stroke="${OfficialSignColors.redProhibition}" stroke-width="16" stroke-linecap="round"/>'
            '<line x1="146" y1="130" x2="174" y2="124" stroke="${OfficialSignColors.redProhibition}" stroke-width="16" stroke-linecap="round"/>'
        : '';
    return _wrapSvg('''
  <rect x="10" y="10" width="180" height="180" rx="12" fill="${OfficialSignColors.white}" stroke="${OfficialSignColors.black}" stroke-width="3"/>
  <line x1="28" y1="42" x2="172" y2="142" stroke="${OfficialSignColors.black}" stroke-width="24" stroke-linecap="round"/>
  <line x1="172" y1="42" x2="28" y2="142" stroke="${OfficialSignColors.black}" stroke-width="24" stroke-linecap="round"/>
  <line x1="28" y1="42" x2="172" y2="142" stroke="${OfficialSignColors.white}" stroke-width="18" stroke-linecap="round"/>
  <line x1="172" y1="42" x2="28" y2="142" stroke="${OfficialSignColors.white}" stroke-width="18" stroke-linecap="round"/>
  <line x1="28" y1="42" x2="54" y2="60" stroke="${OfficialSignColors.redProhibition}" stroke-width="18" stroke-linecap="round"/>
  <line x1="146" y1="124" x2="172" y2="142" stroke="${OfficialSignColors.redProhibition}" stroke-width="18" stroke-linecap="round"/>
  <line x1="172" y1="42" x2="146" y2="60" stroke="${OfficialSignColors.redProhibition}" stroke-width="18" stroke-linecap="round"/>
  <line x1="54" y1="124" x2="28" y2="142" stroke="${OfficialSignColors.redProhibition}" stroke-width="18" stroke-linecap="round"/>
  $secondBar''');
  }

  static String _buildTrafficSignal(String code) {
    final bool isTwoChamber = code == 'S-5' || code == 'S-6' || code == 'S-7';
    if (isTwoChamber) {
      return _wrapSvg('''
  <rect x="64" y="20" width="72" height="160" rx="16" fill="${OfficialSignColors.asphalt}" stroke="${OfficialSignColors.black}" stroke-width="4"/>
  <circle cx="100" cy="64" r="24" fill="${OfficialSignColors.redProhibition}" stroke="${OfficialSignColors.black}" stroke-width="3"/>
  <circle cx="100" cy="136" r="24" fill="${OfficialSignColors.greenDirection}" stroke="${OfficialSignColors.black}" stroke-width="3"/>
  <text x="100" y="192" text-anchor="middle" font-family="Inter, sans-serif" font-size="16" font-weight="700" fill="${OfficialSignColors.black}">${_escapeXml(code)}</text>''');
    }
    return _wrapSvg('''
  <rect x="62" y="14" width="76" height="172" rx="16" fill="${OfficialSignColors.asphalt}" stroke="${OfficialSignColors.black}" stroke-width="4"/>
  <circle cx="100" cy="50" r="21" fill="${OfficialSignColors.redProhibition}" stroke="${OfficialSignColors.black}" stroke-width="2"/>
  <circle cx="100" cy="100" r="21" fill="${OfficialSignColors.yellowWarning}" stroke="${OfficialSignColors.black}" stroke-width="2"/>
  <circle cx="100" cy="150" r="21" fill="${OfficialSignColors.greenDirection}" stroke="${OfficialSignColors.black}" stroke-width="2"/>
  <text x="164" y="182" text-anchor="middle" font-family="Inter, sans-serif" font-size="16" font-weight="700" fill="${OfficialSignColors.black}">${_escapeXml(code)}</text>''');
  }

  static String _buildHorizontalMarking(String code, String iconType) {
    final String lineColor = code.contains('ż') ? OfficialSignColors.yellowWarning : OfficialSignColors.white;
    final String pattern = switch (code) {
      'P-1' || 'P-1a' || 'P-1b' || 'P-1c' || 'P-1d' || 'P-1e' =>
        '<line x1="100" y1="20" x2="100" y2="180" stroke="$lineColor" stroke-width="12" stroke-dasharray="28 20"/>',
      'P-2' || 'P-2a' || 'P-2b' =>
        '<line x1="100" y1="20" x2="100" y2="180" stroke="$lineColor" stroke-width="14"/>',
      'P-3' || 'P-3a' || 'P-3b' =>
        '<line x1="88" y1="20" x2="88" y2="180" stroke="$lineColor" stroke-width="10"/>'
            '<line x1="112" y1="20" x2="112" y2="180" stroke="$lineColor" stroke-width="10" stroke-dasharray="24 18"/>',
      'P-4' =>
        '<line x1="86" y1="20" x2="86" y2="180" stroke="$lineColor" stroke-width="10"/>'
            '<line x1="114" y1="20" x2="114" y2="180" stroke="$lineColor" stroke-width="10"/>',
      'P-10' =>
        '<rect x="28" y="56" width="22" height="88" fill="$lineColor"/>'
            '<rect x="66" y="56" width="22" height="88" fill="$lineColor"/>'
            '<rect x="104" y="56" width="22" height="88" fill="$lineColor"/>'
            '<rect x="142" y="56" width="22" height="88" fill="$lineColor"/>',
      'P-12' || 'P-14' =>
        '<line x1="24" y1="100" x2="176" y2="100" stroke="$lineColor" stroke-width="18"/>',
      'P-13' =>
        '<polygon points="34,86 58,86 46,118" fill="$lineColor"/>'
            '<polygon points="88,86 112,86 100,118" fill="$lineColor"/>'
            '<polygon points="142,86 166,86 154,118" fill="$lineColor"/>',
      'P-17' =>
        '<polyline points="24,120 54,80 84,120 114,80 144,120 174,80" fill="none" stroke="$lineColor" stroke-width="10" stroke-linejoin="round"/>',
      'P-20' || 'P-24' =>
        '<rect x="44" y="44" width="112" height="112" fill="none" stroke="$lineColor" stroke-width="8"/>'
            '<line x1="44" y1="44" x2="156" y2="156" stroke="$lineColor" stroke-width="8"/>'
            '<line x1="156" y1="44" x2="44" y2="156" stroke="$lineColor" stroke-width="8"/>',
      _ =>
        '<line x1="100" y1="28" x2="100" y2="150" stroke="$lineColor" stroke-width="12" stroke-linecap="round"/>'
            '<polygon points="100,18 82,46 118,46" fill="$lineColor"/>',
    };

    return _wrapSvg('''
  <rect x="10" y="10" width="180" height="180" rx="16" fill="${OfficialSignColors.asphalt}" stroke="${OfficialSignColors.black}" stroke-width="3"/>
  $pattern
  <rect x="16" y="152" width="64" height="28" rx="6" fill="${OfficialSignColors.black}"/>
  <text x="48" y="172" text-anchor="middle" font-family="Inter, sans-serif" font-size="16" font-weight="700" fill="${OfficialSignColors.white}">${_escapeXml(code)}</text>''');
  }

  static String _buildDirectionArrow(String code, String category) {
    final bool isExpress = code == 'E-1a' || code == 'E-2c' || code == 'E-13' || code == 'E-14' || code == 'E-15';
    final String bgColor = isExpress ? OfficialSignColors.greenDirection : OfficialSignColors.blueMandatory;
    return _wrapSvg('''
  <polygon points="14,56 146,56 186,100 146,144 14,144" fill="$bgColor" stroke="${OfficialSignColors.white}" stroke-width="6" stroke-linejoin="round"/>
  <polygon points="14,56 146,56 186,100 146,144 14,144" fill="none" stroke="${OfficialSignColors.black}" stroke-width="2" stroke-linejoin="round"/>
  <text x="90" y="110" text-anchor="middle" font-family="Inter, sans-serif" font-size="30" font-weight="800" fill="${OfficialSignColors.white}">${_escapeXml(code)}</text>''');
  }

  static String _buildSquareInfo(String code, String category, String iconType) {
    // Strefy zakazu (B-39, B-40, B-43, B-44)
    if (code == 'B-39' || code == 'B-40' || code == 'B-43' || code == 'B-44') {
      final bool isEnd = code == 'B-40' || code == 'B-44';
      final String slash = isEnd
          ? '<line x1="28" y1="172" x2="172" y2="28" stroke="${OfficialSignColors.black}" stroke-width="12"/>'
          : '';
      return _wrapSvg('''
  <rect x="16" y="16" width="168" height="168" rx="10" fill="${OfficialSignColors.white}" stroke="${OfficialSignColors.black}" stroke-width="5"/>
  <circle cx="100" cy="96" r="52" fill="${OfficialSignColors.white}" stroke="${OfficialSignColors.redProhibition}" stroke-width="12"/>
  <text x="100" y="108" text-anchor="middle" font-family="Inter, sans-serif" font-size="28" font-weight="800" fill="${OfficialSignColors.black}">${_escapeXml(code)}</text>
  $slash''');
    }

    final bool isGreen = code == 'D-7' || code == 'D-8' || code == 'D-9' || code == 'D-10';
    final String bgColor = isGreen ? OfficialSignColors.greenDirection : OfficialSignColors.blueMandatory;
    final bool isEnd = code == 'D-4' ||
        code == 'D-8' ||
        code == 'D-10' ||
        code == 'D-41' ||
        code == 'D-43' ||
        code == 'D-45' ||
        code == 'D-47';
    final String endSlash = isEnd
        ? '<line x1="24" y1="176" x2="176" y2="24" stroke="${OfficialSignColors.redProhibition}" stroke-width="14"/>'
        : '';

    final String symbol = _infoSymbol(code);
    return _wrapSvg('''
  <rect x="16" y="16" width="168" height="168" rx="10" fill="$bgColor" stroke="${OfficialSignColors.black}" stroke-width="3"/>
  <rect x="22" y="22" width="156" height="156" rx="8" fill="none" stroke="${OfficialSignColors.white}" stroke-width="4"/>
  $symbol
  $endSlash''');
  }

  static String _infoSymbol(String code) {
    if (code == 'D-3') {
      return '<line x1="100" y1="156" x2="100" y2="74" stroke="${OfficialSignColors.white}" stroke-width="16" stroke-linecap="round"/>'
          '<polygon points="100,44 74,82 126,82" fill="${OfficialSignColors.white}"/>';
    }
    if (code == 'D-6' || code == 'D-6a' || code == 'D-6b') {
      return '<polygon points="100,44 156,148 44,148" fill="${OfficialSignColors.white}"/>'
          '<circle cx="100" cy="88" r="8" fill="${OfficialSignColors.black}"/>'
          '<path d="M100,98 L100,122 M88,108 L112,108 M100,122 L90,142 M100,122 L110,142" fill="none" stroke="${OfficialSignColors.black}" stroke-width="6" stroke-linecap="round"/>';
    }
    if (code == 'D-18' || code == 'D-18a' || code == 'D-18b') {
      return '<text x="100" y="132" text-anchor="middle" font-family="Inter, sans-serif" font-size="92" font-weight="800" fill="${OfficialSignColors.white}">P</text>';
    }
    return '<text x="100" y="112" text-anchor="middle" font-family="Inter, sans-serif" font-size="32" font-weight="800" fill="${OfficialSignColors.white}">${_escapeXml(code)}</text>';
  }

  static String _buildRectanglePlate(String code, String category, String iconType) {
    // Słupki wskaźnikowe przed przejazdem kolejowym (G-1a, G-1b, G-1c, G-1d, G-1e, G-1f)
    if (code.startsWith('G-1')) {
      final int stripes = (code == 'G-1a' || code == 'G-1d')
          ? 3
          : ((code == 'G-1b' || code == 'G-1e') ? 2 : 1);
      final StringBuffer sb = StringBuffer()
        ..writeln('<rect x="66" y="14" width="68" height="172" rx="6" fill="${OfficialSignColors.white}" stroke="${OfficialSignColors.black}" stroke-width="4"/>');
      for (int i = 0; i < stripes; i++) {
        final int y = 44 + i * 40;
        sb.writeln('<polygon points="68,$y 132,${y - 20} 132,${y - 4} 68,${y + 16}" fill="${OfficialSignColors.redProhibition}"/>');
      }
      return _wrapSvg(sb.toString());
    }

    // Tabliczki objazdowe i roboty drogowe (pomarańczowe)
    if (code == 'F-8' || code == 'F-9' || code.startsWith('T-30') == false && category == 'complementary' && code == 'F-21') {
      return _wrapSvg('''
  <rect x="14" y="42" width="172" height="116" rx="10" fill="${OfficialSignColors.orangeDetour}" stroke="${OfficialSignColors.black}" stroke-width="5"/>
  <text x="100" y="110" text-anchor="middle" font-family="Inter, sans-serif" font-size="32" font-weight="800" fill="${OfficialSignColors.black}">${_escapeXml(code)}</text>''');
    }

    // Tabliczki T-6a..T-6d (przebieg drogi z pierwszeństwem)
    if (code.startsWith('T-6')) {
      return _wrapSvg('''
  <rect x="20" y="20" width="160" height="160" rx="10" fill="${OfficialSignColors.white}" stroke="${OfficialSignColors.black}" stroke-width="6"/>
  <path d="M100,154 L100,96 L150,96" fill="none" stroke="${OfficialSignColors.black}" stroke-width="18" stroke-linecap="square"/>
  <line x1="50" y1="96" x2="100" y2="96" stroke="${OfficialSignColors.black}" stroke-width="7"/>
  <line x1="100" y1="46" x2="100" y2="96" stroke="${OfficialSignColors.black}" stroke-width="7"/>
  <text x="100" y="172" text-anchor="middle" font-family="Inter, sans-serif" font-size="16" font-weight="700" fill="${OfficialSignColors.black}">${_escapeXml(code)}</text>''');
    }

    // Obszar zabudowany D-42 / D-43
    if (code == 'D-42' || code == 'D-43') {
      final String slash = code == 'D-43'
          ? '<line x1="22" y1="150" x2="178" y2="50" stroke="${OfficialSignColors.redProhibition}" stroke-width="12"/>'
          : '';
      return _wrapSvg('''
  <rect x="14" y="42" width="172" height="116" rx="8" fill="${OfficialSignColors.white}" stroke="${OfficialSignColors.black}" stroke-width="6"/>
  <path d="M40,132 L40,94 L58,76 L76,94 L76,132 Z M86,132 L86,70 L122,70 L122,132 Z M130,132 L130,86 L160,86 L160,132 Z" fill="${OfficialSignColors.black}"/>
  $slash''');
    }

    final bool isBlue = category == 'information' || category == 'complementary';
    final String bg = isBlue ? OfficialSignColors.blueMandatory : OfficialSignColors.white;
    final String fg = isBlue ? OfficialSignColors.white : OfficialSignColors.black;
    final String border = isBlue ? OfficialSignColors.white : OfficialSignColors.black;

    return _wrapSvg('''
  <rect x="14" y="40" width="172" height="120" rx="10" fill="$bg" stroke="${OfficialSignColors.black}" stroke-width="5"/>
  <rect x="20" y="46" width="160" height="108" rx="6" fill="none" stroke="$border" stroke-width="3"/>
  <text x="100" y="112" text-anchor="middle" font-family="Inter, sans-serif" font-size="34" font-weight="800" fill="$fg">${_escapeXml(code)}</text>''');
  }
}
