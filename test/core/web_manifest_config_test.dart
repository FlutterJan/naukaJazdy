import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Konfiguracja PWA & Desktop Web (web/)', () {
    test('web/manifest.json zawiera poprawne metadane PWA dla desktopu i OSK', () {
      final manifestFile = File('web/manifest.json');
      expect(manifestFile.existsSync(), isTrue);

      final decoded = jsonDecode(manifestFile.readAsStringSync());
      expect(decoded, isA<Map<String, dynamic>>());
      final manifest = decoded as Map<String, dynamic>;

      expect(manifest['name'], 'Nauka Jazdy – Testy WORD 2026 & Platforma OSK');
      expect(manifest['short_name'], 'Nauka Jazdy');
      expect(manifest['display'], 'standalone');
      expect(manifest['background_color'], '#0B1220');
      expect(manifest['theme_color'], '#2563EB');
      expect(manifest['orientation'], 'any');
      expect(manifest['lang'], 'pl');
      expect(manifest['prefer_related_applications'], isFalse);

      final icons = manifest['icons'] as List<dynamic>;
      expect(icons, isNotEmpty);
      for (final entry in icons) {
        final icon = entry as Map<String, dynamic>;
        final src = icon['src'] as String;
        expect(File('web/$src').existsSync(), isTrue,
            reason: 'Brak pliku ikony web/$src');
      }

      final shortcuts = manifest['shortcuts'] as List<dynamic>;
      expect(shortcuts.length, greaterThanOrEqualTo(3));
      for (final entry in shortcuts) {
        final shortcut = entry as Map<String, dynamic>;
        expect((shortcut['name'] as String).trim(), isNotEmpty);
        expect((shortcut['url'] as String).startsWith('./'), isTrue);
      }
    });

    test('web/index.html posiada polski tytuł, SEO, OpenGraph i ekran ładowania', () {
      final indexFile = File('web/index.html');
      expect(indexFile.existsSync(), isTrue);

      final html = indexFile.readAsStringSync();
      expect(html, contains('<html lang="pl">'));
      expect(
        html,
        contains(
          '<title>Nauka Jazdy – Testy WORD 2026, E-Wykłady OSK i AI Instruktor</title>',
        ),
      );

      // Meta SEO i OpenGraph
      expect(html, contains('name="description"'));
      expect(html, contains('name="theme-color" content="#2563EB"'));
      expect(html, contains('property="og:title"'));
      expect(html, contains('property="og:description"'));
      expect(html, contains('property="og:type" content="website"'));
      expect(html, contains('property="og:locale" content="pl_PL"'));

      // Ekran ładowania w czystym CSS z animowanym kołem kierownicy i auto-ukrywaniem
      expect(html, contains('#0B1220'));
      expect(html, contains('Ładowanie oficjalnej bazy pytań i modułów OSK…'));
      expect(html, contains('osk-steering-wheel'));
      expect(html, contains('prefers-reduced-motion: reduce'));
      expect(html, contains("window.addEventListener('flutter-first-frame'"));
      expect(html, contains('href="manifest.json"'));
      expect(html, contains('src="flutter_bootstrap.js"'));
    });
  });
}
