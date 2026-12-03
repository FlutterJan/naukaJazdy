import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Wydobywa listę ścieżek z sekcji `flutter: -> assets:` w `pubspec.yaml`.
List<String> _extractFlutterAssetsFromPubspec(String pubspecContent) {
  final lines = pubspecContent.split(RegExp(r'\r?\n'));
  final assets = <String>[];
  var inFlutterSection = false;
  var inAssetsSection = false;

  for (final rawLine in lines) {
    final trimmedRight = rawLine.trimRight();
    final trimmed = trimmedRight.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) {
      continue;
    }

    if (!rawLine.startsWith(' ') && !rawLine.startsWith('\t')) {
      inFlutterSection = trimmed == 'flutter:';
      inAssetsSection = false;
      continue;
    }

    if (!inFlutterSection) {
      continue;
    }

    if (RegExp(r'^ {2}[a-zA-Z0-9_]+:').hasMatch(trimmedRight)) {
      inAssetsSection = trimmed == 'assets:';
      continue;
    }

    if (inAssetsSection && trimmed.startsWith('- ')) {
      var entry = trimmed.substring(2).trim();
      final commentIdx = entry.indexOf(' #');
      if (commentIdx != -1) {
        entry = entry.substring(0, commentIdx).trim();
      }
      if ((entry.startsWith('"') && entry.endsWith('"')) ||
          (entry.startsWith("'") && entry.endsWith("'"))) {
        entry = entry.substring(1, entry.length - 1);
      }
      if (entry.isNotEmpty) {
        assets.add(entry);
      }
    }
  }

  return assets;
}

void main() {
  group('Optymalizacja zasobów produkcyjnych (AssetBundleSizeOptimizer)', () {
    late String pubspecContent;
    late List<String> declaredAssets;

    setUpAll(() {
      final pubspecFile = File('pubspec.yaml');
      expect(pubspecFile.existsSync(), isTrue);
      pubspecContent = pubspecFile.readAsStringSync();
      declaredAssets = _extractFlutterAssetsFromPubspec(pubspecContent);
    });

    test('pubspec.yaml deklaruje wszystkie wymagane zasoby runtime i brak .xlsx', () {
      expect(declaredAssets, isNotEmpty);

      // Brak referencji do arkuszy Excela w manifeście bundla
      for (final asset in declaredAssets) {
        expect(
          asset.toLowerCase().endsWith('.xlsx'),
          isFalse,
          reason: 'Plik .xlsx nie może być pakowany w runtime: $asset',
        );
      }

      // Weryfikacja obowiązkowych plików i folderów (bez ciężkich SVG i duplikatów CSV)
      expect(declaredAssets, contains('assets/DANE1.csv'));
      expect(declaredAssets, contains('assets/road_signs_pl.json'));
      expect(declaredAssets, contains('assets/signs_png/'));
      expect(declaredAssets, isNot(contains('assets/pogrupowaneBazy/')));
      expect(declaredAssets, isNot(contains('assets/signs_svg/')));
      expect(declaredAssets.any((a) => a.contains('signs_svg')), isFalse);
      expect(declaredAssets.any((a) => a.contains('pogrupowaneBazy')), isFalse);
      expect(declaredAssets, contains('assets/flagPL.png'));
      expect(declaredAssets, contains('assets/flagGER.png'));
      expect(declaredAssets, contains('assets/flagENG.png'));
      expect(declaredAssets, contains('assets/flagUKR.png'));
    });

    test('wszystkie zasoby zadeklarowane w pubspec.yaml istnieją na dysku', () {
      for (final assetPath in declaredAssets) {
        if (assetPath.endsWith('/')) {
          final dir = Directory(assetPath);
          expect(
            dir.existsSync(),
            isTrue,
            reason: 'Brak zadeklarowanego katalogu zasobów: $assetPath',
          );
          final files = dir.listSync().whereType<File>().toList();
          expect(
            files,
            isNotEmpty,
            reason: 'Zadeklarowany katalog zasobów jest pusty: $assetPath',
          );
        } else {
          final file = File(assetPath);
          expect(
            file.existsSync(),
            isTrue,
            reason: 'Brak zadeklarowanego pliku zasobu: $assetPath',
          );
          expect(
            file.lengthSync(),
            greaterThan(0),
            reason: 'Zadeklarowany plik zasobu jest pusty: $assetPath',
          );
        }
      }

      // Weryfikacja 418 plików PNG znaków drogowych
      final signsPngDir = Directory('assets/signs_png');
      expect(signsPngDir.existsSync(), isTrue);
      final pngFiles = signsPngDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.toLowerCase().endsWith('.png'))
          .toList();
      expect(pngFiles, hasLength(418));

      // Brak ciężkich zduplikowanych katalogów w assets/
      expect(Directory('assets/signs_svg').existsSync(), isFalse);
      expect(Directory('assets/pogrupowaneBazy').existsSync(), isFalse);
    });

    test('katalog assets/ nie zawiera żadnych plików .xlsx ani .svg', () {
      final assetsDir = Directory('assets');
      expect(assetsDir.existsSync(), isTrue);

      final forbiddenFiles = assetsDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) {
            final lower = f.path.toLowerCase();
            return lower.endsWith('.xlsx') || lower.endsWith('.svg');
          })
          .toList();

      expect(
        forbiddenFiles,
        isEmpty,
        reason:
            'Katalog assets/ nie może zawierać plików .xlsx ani .svg: ${forbiddenFiles.map((f) => f.path).join(', ')}',
      );
    });

    test('surowe arkusze referencyjne .xlsx są bezpiecznie w tool/reference_data/', () {
      const expectedReferenceFiles = [
        'tool/reference_data/DANE.xlsx',
        'tool/reference_data/katalog_pytania_egzminacyjne_kandydat_01072024.xlsx',
        'tool/reference_data/pytaniaNaukaJazdy.xlsx',
      ];

      for (final path in expectedReferenceFiles) {
        final file = File(path);
        expect(
          file.existsSync(),
          isTrue,
          reason: 'Brak przeniesionego pliku referencyjnego: $path',
        );
        expect(file.lengthSync(), greaterThan(0));
      }
    });
  });
}
