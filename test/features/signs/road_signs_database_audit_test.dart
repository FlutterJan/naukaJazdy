import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';

const Set<String> _validSignShapes = <String>{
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

final RegExp _signCodePattern = RegExp(r'^[A-Z]{1,3}(?:-\d+[a-z]?|B|T|k)?$');

void main() {
  late String rawJson;
  late List<dynamic> rawSigns;
  late RoadSignRepository repository;

  setUpAll(() {
    final file = File('assets/road_signs_pl.json');
    expect(file.existsSync(), isTrue, reason: 'Brak pliku assets/road_signs_pl.json');
    rawJson = file.readAsStringSync();
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    rawSigns = decoded['signs'] as List<dynamic>;

    repository = RoadSignRepository.detached();
    repository.parseFromJsonString(rawJson);
  });

  group('Audyt bazy polskich znaków drogowych (Dz.U. 2019 poz. 2310)', () {
    test('zawiera co najmniej 359 znaków o unikalnych, poprawnych kodach', () {
      expect(rawSigns.length, greaterThanOrEqualTo(359));
      expect(repository.allSigns.length, rawSigns.length);

      final Set<String> codes = <String>{};
      for (final sign in repository.allSigns) {
        expect(
          _signCodePattern.hasMatch(sign.code),
          isTrue,
          reason: 'Niepoprawny format kodu: ${sign.code}',
        );
        expect(
          codes.add(sign.code),
          isTrue,
          reason: 'Zduplikowany kod znaku: ${sign.code}',
        );
      }
    });

    test('wszystkie znaki mają niepuste nazwy w 4 językach (PL, EN, DE, UA) i opis prawny', () {
      for (final sign in repository.allSigns) {
        expect(sign.namePl, isNotEmpty, reason: '${sign.code}: puste namePl');
        expect(sign.nameEn, isNotEmpty, reason: '${sign.code}: puste nameEn');
        expect(sign.nameDe, isNotEmpty, reason: '${sign.code}: puste nameDe');
        expect(sign.nameUk, isNotEmpty, reason: '${sign.code}: puste nameUk');
        expect(sign.descriptionPl, isNotEmpty, reason: '${sign.code}: puste descriptionPl');
        expect(sign.legalRule, isNotEmpty, reason: '${sign.code}: puste legalRule');
      }
    });

    test('wszystkie znaki mają oficjalne pola Czerwonej Księgi i poprawne referencje confusedWithCodes', () {
      final Set<String> allCodes = repository.allSigns.map((s) => s.code).toSet();
      final List<File> pngFiles = Directory('assets/signs_png')
          .listSync()
          .whereType<File>()
          .where((File f) => f.path.toLowerCase().endsWith('.png'))
          .toList(growable: false);
      expect(pngFiles, hasLength(418));

      for (final sign in repository.allSigns) {
        expect(
          sign.officialAssetPath,
          startsWith('assets/signs_png/'),
          reason: '${sign.code}: niepoprawne officialAssetPath',
        );
        expect(
          sign.officialAssetPath,
          endsWith('.png'),
          reason: '${sign.code}: officialAssetPath nie kończy się na .png',
        );
        expect(
          File(sign.officialAssetPath).existsSync(),
          isTrue,
          reason: '${sign.code}: brak pliku PNG ${sign.officialAssetPath}',
        );
        expect(
          _validSignShapes.contains(sign.signShape),
          isTrue,
          reason: '${sign.code}: nieznany signShape=${sign.signShape}',
        );
        expect(
          sign.wordTrapNotePl,
          isNotEmpty,
          reason: '${sign.code}: puste wordTrapNotePl',
        );
        expect(
          sign.penaltyInfoPl,
          isNotEmpty,
          reason: '${sign.code}: puste penaltyInfoPl',
        );

        for (final confusedCode in sign.confusedWithCodes) {
          expect(
            confusedCode,
            isNot(equals(sign.code)),
            reason: '${sign.code}: confusedWithCodes wskazuje na siebie',
          );
          expect(
            allCodes.contains(confusedCode),
            isTrue,
            reason: '${sign.code}: confusedWithCodes zawiera nieistniejący kod $confusedCode',
          );
        }
      }
    });

    test('weryfikacja kluczowych znaków egzaminacyjnych i kompatybilność wsteczna parsera', () {
      final RoadSignModel? b20 = repository.getSignByCode('B-20');
      expect(b20, isNotNull);
      expect(b20!.namePl, 'STOP');
      expect(b20.signShape, 'octagon_stop');
      expect(b20.confusedWithCodes, contains('A-7'));

      final RoadSignModel? d40 = repository.getSignByCode('D-40');
      expect(d40, isNotNull);
      expect(d40!.wordTrapNotePl, contains('20 km/h'));

      final RoadSignModel legacySign = RoadSignModel.fromJson(const <String, dynamic>{
        'code': 'C-13/16',
        'category': 'mandatory',
        'namePl': 'Droga dla pieszych i rowerów',
        'nameEn': 'Shared path',
        'nameDe': 'Gemeinsamer Geh- und Radweg',
        'nameUk': 'Спільна доріжка',
        'descriptionPl': 'Opis',
        'legalRule': 'Reguła',
        'svgOrIconType': 'shared',
      });
      expect(legacySign.officialAssetPath, 'assets/signs_png/C-13_16.png');
      expect(legacySign.confusedWithCodes, isEmpty);

      final RoadSignModel legacySvgJsonSign = RoadSignModel.fromJson(
        const <String, dynamic>{
          'code': 'B-20',
          'category': 'prohibition',
          'namePl': 'STOP',
          'nameEn': 'STOP',
          'nameDe': 'Halt',
          'nameUk': 'STOP',
          'descriptionPl': 'Opis',
          'legalRule': 'Reguła',
          'svgOrIconType': 'stop',
          'officialAssetPath': 'assets/signs_svg/B-20.svg',
        },
      );
      expect(legacySvgJsonSign.officialAssetPath, 'assets/signs_png/B-20.png');
    });
  });
}
