import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';

void main() {
  const Set<String> allowedColors = <String>{
    '#F5B800',
    '#D40000',
    '#FFFFFF',
    '#0055A5',
    '#007A33',
    '#FF7F00',
    '#374151',
    '#000000',
  };

  final RegExp hexColorRegex = RegExp(r'#[0-9A-Fa-f]{6}\b');

  group('Oficjalne wektory SVG polskich znaków drogowych (assets/signs_svg/)', () {
    test('Każdy znak z assets/road_signs_pl.json posiada niepusty, poprawny plik SVG', () {
      final File jsonFile = File('assets/road_signs_pl.json');
      expect(jsonFile.existsSync(), isTrue, reason: 'Brak pliku assets/road_signs_pl.json');

      final Map<String, dynamic> decoded =
          jsonDecode(jsonFile.readAsStringSync()) as Map<String, dynamic>;
      final List<dynamic> rawSigns = decoded['signs'] as List<dynamic>;
      expect(rawSigns.length, greaterThanOrEqualTo(359));

      for (final dynamic item in rawSigns) {
        final RoadSignModel sign =
            RoadSignModel.fromJson(item as Map<String, dynamic>);
        expect(sign.officialAssetPath, isNotEmpty,
            reason: 'Znak ${sign.code} nie ma officialAssetPath');

        final File svgFile = File(sign.officialAssetPath);
        expect(
          svgFile.existsSync(),
          isTrue,
          reason: 'Brak pliku SVG dla znaku ${sign.code}: ${sign.officialAssetPath}',
        );

        final String svgContent = svgFile.readAsStringSync().trim();
        expect(svgContent, isNotEmpty,
            reason: 'Pusty plik SVG dla znaku ${sign.code}');
        expect(svgContent.contains('<svg'), isTrue,
            reason: 'Brak znacznika <svg> w ${sign.officialAssetPath}');
        expect(svgContent.contains('</svg>'), isTrue,
            reason: 'Brak znacznika </svg> w ${sign.officialAssetPath}');
        expect(svgContent.contains('viewBox='), isTrue,
            reason: 'Brak atrybutu viewBox w ${sign.officialAssetPath}');

        for (final Match match in hexColorRegex.allMatches(svgContent)) {
          final String color = match.group(0)!.toUpperCase();
          expect(
            allowedColors.contains(color),
            isTrue,
            reason:
                'Niedozwolony kolor $color w ${sign.officialAssetPath} (znak ${sign.code})',
          );
        }
      }
    });

    test('Manifest assets/signs_svg/manifest.json potwierdza 100% kompletności', () {
      final File manifestFile = File('assets/signs_svg/manifest.json');
      expect(manifestFile.existsSync(), isTrue,
          reason: 'Brak pliku assets/signs_svg/manifest.json');

      final Map<String, dynamic> manifest =
          jsonDecode(manifestFile.readAsStringSync()) as Map<String, dynamic>;
      expect(manifest['completenessPercent'], equals(100.0));
      expect((manifest['missingCodes'] as List<dynamic>), isEmpty);

      final Map<String, dynamic> filesMap =
          manifest['files'] as Map<String, dynamic>;
      final File jsonFile = File('assets/road_signs_pl.json');
      final List<dynamic> rawSigns =
          (jsonDecode(jsonFile.readAsStringSync()) as Map<String, dynamic>)['signs']
              as List<dynamic>;

      expect(filesMap.length, equals(rawSigns.length));
      for (final dynamic item in rawSigns) {
        final String code = (item as Map<String, dynamic>)['code'] as String;
        expect(filesMap.containsKey(code), isTrue,
            reason: 'Manifest nie zawiera mapowania dla znaku $code');
        final String fileName = filesMap[code] as String;
        expect(File('assets/signs_svg/$fileName').existsSync(), isTrue,
            reason: 'Plik z manifestu $fileName nie istnieje');
      }
    });

    testWidgets('flutter_svg renderuje reprezentatywne oficjalne pliki SVG bez błędów',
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
            body: Column(
              children: sampleCodes.map((String code) {
                final String svg = File('assets/signs_svg/$code.svg').readAsStringSync();
                return SizedBox(
                  width: 48,
                  height: 48,
                  child: SvgPicture.string(svg),
                );
              }).toList(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byType(SvgPicture), findsNWidgets(sampleCodes.length));
    });
  });
}
