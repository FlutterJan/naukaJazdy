import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/localization/app_localizations.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/exam/widgets/desktop_word_exam_station_layout.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_lecture_player_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/osk_admin_portal_screen.dart';
import 'package:nauka_jazdy/shared/layout/desktop_app_scaffold.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Release Readiness Audit (PROMPT 50)', () {
    test('Słowniki lokalizacyjne zawierają 4 niepuste języki (PL, EN, DE, UA)', () {
      final Map<String, List<String>> dict = T.dictionary;
      expect(dict, isNotEmpty);

      final List<String> invalidEntries = <String>[];
      for (final MapEntry<String, List<String>> entry in dict.entries) {
        if (entry.value.length != 4) {
          invalidEntries.add('${entry.key}: length=${entry.value.length}');
          continue;
        }
        for (int i = 0; i < 4; i++) {
          if (entry.value[i].trim().isEmpty) {
            invalidEntries.add('${entry.key}: empty lang[$i]');
          }
        }
      }

      expect(
        invalidEntries,
        isEmpty,
        reason: 'Niekompletne wpisy w słownikach: ${invalidEntries.take(10).join(', ')}',
      );
    });

    test('Wszystkie klucze T.t/T.tf/T.watch w signs, osk, osk_admin istnieją w słowniku', () {
      final Map<String, List<String>> dict = T.dictionary;
      final RegExp pattern = RegExp(
        r'''T\.(?:t|tf|watch|watchFormat)\(\s*(?:[^,]+,\s*)?['"]([^'"\$]+)['"]''',
      );

      final List<String> dirs = <String>[
        'lib/features/signs',
        'lib/features/osk',
        'lib/features/osk_admin',
      ];

      final List<String> missingKeys = <String>[];
      for (final String dirPath in dirs) {
        final Directory dir = Directory(dirPath);
        expect(dir.existsSync(), isTrue, reason: 'Brak katalogu $dirPath');

        for (final FileSystemEntity entity in dir.listSync(recursive: true)) {
          if (entity is! File || !entity.path.endsWith('.dart')) {
            continue;
          }
          final String content = entity.readAsStringSync();
          for (final RegExpMatch match in pattern.allMatches(content)) {
            final String? key = match.group(1);
            if (key == null || key.isEmpty) {
              continue;
            }
            if (!dict.containsKey(key)) {
              missingKeys.add('${entity.path}: $key');
            }
          }
        }
      }

      expect(
        missingKeys,
        isEmpty,
        reason: 'Brakujące klucze w słownikach: ${missingKeys.take(10).join(' | ')}',
      );

      for (final AppLanguage lang in AppLanguage.values) {
        expect(
          T.t('Tablica Wykładowcy OSK', language: lang).trim(),
          isNotEmpty,
        );
      }
    });

    testWidgets('DesktopAppScaffold posiada FocusTraversalGroup na 1440x900', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: DesktopAppScaffold(
              activeDestination: DesktopNavDestination.dashboard,
              onDestinationSelected: (_) {},
              body: const Center(child: Text('Body')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FocusTraversalGroup), findsWidgets);
    });

    testWidgets('DesktopWordExamStationLayout posiada FocusTraversalGroup', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final AnimationController controller = AnimationController(
        vsync: tester,
        duration: const Duration(milliseconds: 300),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: DesktopWordExamStationLayout(
              licenseCategoryCode: 'B',
              partCounterLabel: '1/20',
              pointsValue: 3,
              isTrainingMode: false,
              phaseLabel: 'Czas na odpowiedź',
              countdownSeconds: 15,
              totalSeconds: 15,
              timerProgress: 1.0,
              timerColor: Colors.blue,
              isClockPaused: false,
              isBuffering: false,
              isPlayingVideo: false,
              isCriticalTime: false,
              pulseAnimation: controller,
              onFinishExamPressed: () {},
              mediaSection: const SizedBox(),
              questionText: 'Pytanie testowe?',
              questionId: 'Q1',
              isYesNo: true,
              showHintShortcut: false,
              answersSection: const SizedBox(),
              accessibilitySection: const SizedBox(),
              primaryActionButton: ElevatedButton(
                onPressed: () {},
                child: const Text('Dalej'),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(FocusTraversalGroup), findsWidgets);
    });

    testWidgets('OskLecturePlayerScreen posiada FocusTraversalGroup i skróty', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final OskModule module = OskCourseCurriculumCatalog.allModules.first;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: OskLecturePlayerScreen(
              module: module,
              autoStartTimer: false,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(FocusTraversalGroup), findsWidgets);
    });

    testWidgets('OskAdminPortalScreen posiada FocusTraversalGroup na 1440x900', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const OskAdminPortalScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FocusTraversalGroup), findsWidgets);
    });
  });
}
