import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OSK Web Deployment Script & Documentation (PROMPT 72)', () {
    test('tool/build_osk_web_release.sh exists, is executable, and passes bash -n', () {
      final File scriptFile = File('tool/build_osk_web_release.sh');
      expect(scriptFile.existsSync(), isTrue);

      final FileStat stat = scriptFile.statSync();
      // Verify owner execute bit (0100) on POSIX systems.
      if (!Platform.isWindows) {
        expect(stat.mode & 0x40, isNonZero, reason: 'Script must have +x permission');
      }

      final ProcessResult syntaxCheck = Process.runSync('bash', <String>['-n', scriptFile.path]);
      expect(
        syntaxCheck.exitCode,
        0,
        reason: 'bash -n failed: ${syntaxCheck.stderr}',
      );

      final String content = scriptFile.readAsStringSync();
      expect(content, contains('set -euo pipefail'));
      expect(content, contains('flutter analyze'));
      expect(content, contains('assets/road_signs_pl.json'));
      expect(content, contains('assets/signs_svg'));
      expect(content, contains('flutter build web --release'));
      expect(content, contains('index.html'));
      expect(content, contains('manifest.json'));
      expect(content, contains('flutter_bootstrap.js'));
      expect(content, contains('main.dart.js'));
      expect(content, contains('du -sh'));
      expect(content, contains('firebase deploy --only hosting'));
      expect(content, contains('wrangler pages deploy build/web'));
      expect(content, contains('netlify-cli deploy --prod --dir=build/web'));
    });

    test('OSK_WEB_DEPLOYMENT.md contains 3-step hosting guide and all 4 direct URLs', () {
      final File docFile = File('OSK_WEB_DEPLOYMENT.md');
      expect(docFile.existsSync(), isTrue);

      final String doc = docFile.readAsStringSync();
      expect(doc, contains('Firebase Hosting'));
      expect(doc, contains('Cloudflare Pages'));
      expect(doc, contains('./tool/build_osk_web_release.sh'));
      expect(doc, contains('https://twojadomena.pl/'));
      expect(doc, contains('https://twojadomena.pl/#/osk/kiosk'));
      expect(doc, contains('https://twojadomena.pl/#/dla-szkol-jazdy'));
      expect(doc, contains('https://twojadomena.pl/#/osk-admin'));
    });

    test('Web routing and PWA files support all OSK web entrypoints', () {
      final File routerFile = File('lib/core/router/app_router.dart');
      expect(routerFile.existsSync(), isTrue);
      final String routerSource = routerFile.readAsStringSync();

      expect(routerSource, contains("path: '/osk/kiosk'"));
      expect(routerSource, contains("path: '/dla-szkol-jazdy'"));
      expect(routerSource, contains("path: '/osk-admin'"));
      expect(routerSource, contains("state.matchedLocation == '/dla-szkol-jazdy'"));
      expect(routerSource, contains("state.matchedLocation == '/osk-admin'"));

      expect(File('web/index.html').existsSync(), isTrue);
      expect(File('web/manifest.json').existsSync(), isTrue);
    });
  });
}
