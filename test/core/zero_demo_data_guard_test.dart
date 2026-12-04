import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/services/platform_remote_config_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Zero-Demo Production Code Guard (F12)', () {
    /// Zakazane ciągi danych demonstracyjnych, sztywnych PIN-ów, fikcyjnych
    /// szkół, instruktorów, prywatnych adresów e-mail i serwerów z okresu demo.
    const List<String> forbiddenDemoStrings = <String>[
      'OSK-EXPERT-WAW',
      '525-299-10-42',
      'Marszałkowska 84/92',
      'jan.zam2006@gmail.com',
      'DW 4829X',
      'DW 9102Y',
      'DW 7315K',
      'DW 5504M',
      'osk-autostart.pl',
      'oskexpert.krakow.pl',
      "defaultPin = '1234'",
      "defaultDemoPin = '2026'",
      'defaultInstructorPin',
      'OSK_PAIRING_INTEGRITY_2026_V1',
      'srv75229.seohost.com.pl',
      'b2c_local_user',
      'api.naukajazdy-osk.pl',
      'OSK Partner 2026',
      'Piotr Nowak',
      'Marek Kowalczyk',
      'Anna Kowalska',
      'Karolina Wiśniewska',
      'seedDemoAnnouncementsIfEmpty',
      'buildSeedChecklist',
      '_RawTopicSeed',
      'grp_default_b_wieczorowa',
      'B-2026/11 Dzienna',
      'Nauka Jazdy – Platforma Szkoleniowa OSK Sp. z o.o.',
      'Demo z 25 kursantami',
    ];

    test(
      'katalog lib/ nie zawiera żadnych zakazanych ciągów demo ani sztywnych PIN-ów',
      () {
        final Directory libDir = Directory('lib');
        expect(libDir.existsSync(), isTrue);

        final List<File> dartFiles = libDir
            .listSync(recursive: true)
            .whereType<File>()
            .where((File f) => f.path.endsWith('.dart'))
            .toList(growable: false)
          ..sort((File a, File b) => a.path.compareTo(b.path));

        expect(dartFiles, isNotEmpty);

        final List<String> violations = <String>[];
        for (final File file in dartFiles) {
          final List<String> lines = file.readAsLinesSync();
          for (int i = 0; i < lines.length; i++) {
            final String line = lines[i];
            for (final String forbidden in forbiddenDemoStrings) {
              if (line.contains(forbidden)) {
                violations.add(
                  '${file.path}:${i + 1} zawiera zakazany ciąg "$forbidden"',
                );
              }
            }
          }
        }

        expect(
          violations,
          isEmpty,
          reason:
              'Wykryto pozostałości danych demo w kodzie produkcyjnym:\n${violations.join('\n')}',
        );
      },
    );

    test(
      'PlatformRemoteConfigService domyślnie ukrywa podgląd demo B2B i wczytuje cache offline',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();

        final PlatformRemoteConfigService service =
            PlatformRemoteConfigService.instance;
        service.resetForTesting();
        addTearDown(service.resetForTesting);

        await service.initialize(prefs: prefs);

        expect(service.enableB2bDemoPreview, isFalse);
        expect(service.mediaCdnPrimaryUrl, isEmpty);
        expect(service.mediaCdnFallbackUrl, isEmpty);

        service.configureForTesting(
          mediaCdnPrimaryUrl: 'https://cdn.naukajazdy.example/',
          mediaCdnFallbackUrl: 'https://mirror.naukajazdy.example/',
          enableB2bDemoPreview: true,
        );

        expect(service.enableB2bDemoPreview, isTrue);
        expect(
          service.mediaCdnPrimaryUrl,
          'https://cdn.naukajazdy.example/',
        );
        expect(
          service.mediaCdnFallbackUrl,
          'https://mirror.naukajazdy.example/',
        );
      },
    );
  });
}
