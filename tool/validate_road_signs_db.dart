import 'dart:convert';
import 'dart:io';

/// Oficjalne kształty geometryczne znaków wg Załącznika („Czerwona Księga”, Dz.U. 2019 poz. 2310).
const Set<String> kValidSignShapes = <String>{
  'triangle_warning',
  'triangle_inverted_yield',
  'circle_prohibition',
  'circle_mandatory',
  'octagon_stop',
  'square_info',
  'diamond_priority',
  'rectangle_plate',
  'direction_arrow',
  'cross_st_andrew',
  'road_marking_horizontal',
  'traffic_signal',
};

final RegExp kSignCodePattern = RegExp(r'^[A-Z]{1,2}(?:-\d+[a-z]?|B|T)$');

void main(List<String> args) {
  final String filePath = args.isNotEmpty ? args.first : 'assets/road_signs_pl.json';
  final File file = File(filePath);
  if (!file.existsSync()) {
    stderr.writeln('❌ Nie znaleziono pliku bazy znaków: $filePath');
    exit(1);
  }

  final dynamic decoded = jsonDecode(file.readAsStringSync());
  if (decoded is! Map<String, dynamic> || decoded['signs'] is! List<dynamic>) {
    stderr.writeln('❌ Nieprawidłowa struktura JSON w $filePath (brak listy "signs").');
    exit(1);
  }

  final List<dynamic> rawSigns = decoded['signs'] as List<dynamic>;
  final List<String> errors = <String>[];
  final Set<String> seenCodes = <String>{};
  final List<Map<String, dynamic>> parsedSigns = <Map<String, dynamic>>[];

  if (rawSigns.length < 359) {
    errors.add('Oczekiwano co najmniej 359 znaków, znaleziono: ${rawSigns.length}.');
  }

  for (int i = 0; i < rawSigns.length; i++) {
    final dynamic item = rawSigns[i];
    if (item is! Map<String, dynamic>) {
      errors.add('Rekord #$i nie jest obiektem JSON.');
      continue;
    }
    parsedSigns.add(item);

    final String code = (item['code'] as String? ?? '').trim();
    if (code.isEmpty) {
      errors.add('Rekord #$i ma pusty kod.');
      continue;
    }
    if (!kSignCodePattern.hasMatch(code)) {
      errors.add('Nieprawidłowy format kodu znaku "$code" (rekord #$i).');
    }
    if (!seenCodes.add(code)) {
      errors.add('Zduplikowany kod znaku: "$code".');
    }

    for (final field in const <String>[
      'category',
      'namePl',
      'nameEn',
      'nameDe',
      'nameUk',
      'descriptionPl',
      'legalRule',
      'officialAssetPath',
      'signShape',
      'wordTrapNotePl',
      'penaltyInfoPl',
    ]) {
      final String value = (item[field] as String? ?? '').trim();
      if (value.isEmpty) {
        errors.add('Znak "$code" ma puste pole "$field".');
      }
    }

    final String shape = (item['signShape'] as String? ?? '').trim();
    if (shape.isNotEmpty && !kValidSignShapes.contains(shape)) {
      errors.add('Znak "$code" ma nieznany kształt signShape="$shape".');
    }

    final String assetPath = (item['officialAssetPath'] as String? ?? '').trim();
    if (assetPath.isNotEmpty &&
        (!assetPath.startsWith('assets/signs_png/') || !assetPath.endsWith('.png'))) {
      errors.add('Znak "$code" ma nieprawidłową ścieżkę officialAssetPath="$assetPath".');
    }
  }

  for (final sign in parsedSigns) {
    final String code = (sign['code'] as String? ?? '').trim();
    final dynamic confusedRaw = sign['confusedWithCodes'];
    if (confusedRaw is! List<dynamic>) {
      errors.add('Znak "$code" nie ma listy "confusedWithCodes".');
      continue;
    }
    for (final dynamic ref in confusedRaw) {
      if (ref is! String || ref.trim().isEmpty) {
        errors.add('Znak "$code" ma pusty lub niepoprawny wpis w "confusedWithCodes".');
        continue;
      }
      final String refCode = ref.trim();
      if (refCode == code) {
        errors.add('Znak "$code" wskazuje na samego siebie w "confusedWithCodes".');
      }
      if (!seenCodes.contains(refCode)) {
        errors.add('Znak "$code" wskazuje na nieistniejący kod "$refCode" w "confusedWithCodes".');
      }
    }
  }

  if (errors.isNotEmpty) {
    stderr.writeln('❌ Audyt bazy znaków zakończony błędami (${errors.length}):');
    for (final err in errors.take(30)) {
      stderr.writeln('  - $err');
    }
    exit(1);
  }

  stdout.writeln('✅ Audyt bazy znaków OK: zweryfikowano ${parsedSigns.length} unikalnych znaków.');
}
