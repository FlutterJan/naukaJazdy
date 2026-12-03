import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';

bool _hasValidPngSignature(File file) {
  final List<int> bytes = file.readAsBytesSync();
  if (bytes.length < 8) return false;
  const List<int> pngHeader = <int>[
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ];
  for (int i = 0; i < pngHeader.length; i++) {
    if (bytes[i] != pngHeader[i]) return false;
  }
  return true;
}

void main() {
  group('Oficjalne grafiki PNG polskich znaków drogowych (assets/signs_png/)', () {
    test(
      'Każdy z 418 znaków z assets/road_signs_pl.json posiada niepusty, poprawny plik PNG i brak assets/signs_svg/',
      () {
        expect(
          Directory('assets/signs_svg').existsSync(),
          isFalse,
          reason: 'Ciężki katalog assets/signs_svg/ nie może znajdować się w bundlu',
        );

        final Directory pngDir = Directory('assets/signs_png');
        expect(pngDir.existsSync(), isTrue, reason: 'Brak katalogu assets/signs_png');
        final List<File> pngFiles = pngDir
            .listSync()
            .whereType<File>()
            .where((File f) => f.path.toLowerCase().endsWith('.png'))
            .toList(growable: false);
        expect(pngFiles, hasLength(418));

        final File jsonFile = File('assets/road_signs_pl.json');
        expect(jsonFile.existsSync(), isTrue, reason: 'Brak pliku assets/road_signs_pl.json');

        final Map<String, dynamic> decoded =
            jsonDecode(jsonFile.readAsStringSync()) as Map<String, dynamic>;
        final List<dynamic> rawSigns = decoded['signs'] as List<dynamic>;
        expect(rawSigns, hasLength(418));

        for (final dynamic item in rawSigns) {
          final RoadSignModel sign =
              RoadSignModel.fromJson(item as Map<String, dynamic>);
          expect(
            sign.officialAssetPath,
            startsWith('assets/signs_png/'),
            reason: 'Znak ${sign.code} powinien wskazywać na assets/signs_png/',
          );
          expect(
            sign.officialAssetPath,
            endsWith('.png'),
            reason: 'Znak ${sign.code} powinien mieć rozszerzenie .png',
          );
          expect(
            sign.imageUrl,
            equals(sign.officialAssetPath),
            reason: 'Znak ${sign.code} ma niespójne imageUrl i officialAssetPath',
          );

          final File pngFile = File(sign.officialAssetPath);
          expect(
            pngFile.existsSync(),
            isTrue,
            reason: 'Brak pliku PNG dla znaku ${sign.code}: ${sign.officialAssetPath}',
          );
          expect(
            pngFile.lengthSync(),
            greaterThan(0),
            reason: 'Pusty plik PNG dla znaku ${sign.code}',
          );
          expect(
            _hasValidPngSignature(pngFile),
            isTrue,
            reason: 'Uszkodzony nagłówek PNG w ${sign.officialAssetPath}',
          );
        }
      },
    );

    testWidgets('RoadSignBadge renderuje reprezentatywne oficjalne znaki PNG bez błędów',
        (WidgetTester tester) async {
      const List<String> sampleCodes = <String>[
        'A-1',
        'A-7',
        'B-20',
        'B-33',
        'C-5',
        'D-1',
        'G-3',
        'P-10',
        'S-1',
        'T-6a',
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: sampleCodes.map((String code) {
                  return RoadSignBadge(
                    code: code,
                    imageUrl: RoadSignModel.defaultPngAssetPath(code),
                    officialAssetPath: RoadSignModel.defaultOfficialAssetPath(code),
                    size: 48,
                    showCodeLabel: false,
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byType(RoadSignBadge), findsNWidgets(sampleCodes.length));
      expect(find.byType(Image), findsNWidgets(sampleCodes.length));
    });
  });
}
