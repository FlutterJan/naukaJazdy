import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/features/exam/exam_results_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/exam/widgets/shareable_result_card.dart';
import 'package:nauka_jazdy/features/profile/presentation/profile_screen.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
  });

  group('Widget tests: ShareableResultCard & ProfileScreen Legal/Reset', () {
    testWidgets(
        'ExamResultsScreen shows Udostępnij wynik, previews ShareableResultCard (XX/74 pkt – EGZAMIN ZDANY), copies formatted summary and generates PNG',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppSettingsNotifier.keyLanguageIndex: 0,
      });
      final prefs = await SharedPreferences.getInstance();

      String? copiedClipboardText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'Clipboard.setData') {
            copiedClipboardText =
                (call.arguments as Map<dynamic, dynamic>)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ExamResultsScreen(
              score: 74,
              totalQuestions: 32,
              elapsedDuration: Duration(minutes: 7, seconds: 25),
              kategoriaPrawaJazdy: 1,
              examFormat: ExamFormat.fullWord,
              results: <Map<String, dynamic>>[
                <String, dynamic>{
                  'questionId': 1,
                  'questionText': 'Czy wolno jechać pod prąd?',
                  'userAnswer': 'Nie',
                  'correctAnswer': 'Nie',
                  'isCorrect': true,
                  'points': 3,
                },
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('exam_share_result_button')),
      );
      await tester.tap(find.byKey(const Key('exam_share_result_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('shareable_result_certificate_card')),
        findsOneWidget,
      );
      expect(find.text('74 / 74 pkt – EGZAMIN ZDANY'), findsOneWidget);
      expect(find.text('Kat. B'), findsWidgets);
      expect(find.text('7m 25s'), findsWidgets);

      await tester.ensureVisible(
        find.byKey(const Key('share_result_copy_button')),
      );
      await tester.tap(find.byKey(const Key('share_result_copy_button')));
      await tester.pumpAndSettle();

      expect(copiedClipboardText, isNotNull);
      expect(copiedClipboardText, contains('74 / 74 pkt – EGZAMIN ZDANY'));
      expect(copiedClipboardText, contains('Kat. B'));
      expect(copiedClipboardText, contains('7m 25s'));

      // Zamykamy arkusz i weryfikujemy generowanie grafiki PNG certyfikatu.
      Navigator.of(
        tester.element(find.byKey(const Key('share_result_copy_button'))),
      ).pop();
      await tester.pumpAndSettle();

      Uint8List? generatedPng;
      String? savedPngPath;
      unawaited(
        showShareableResultSheet(
          tester.element(find.byType(Scaffold).first),
          score: 74,
          maxPoints: 74,
          passed: true,
          licenseCode: 'B',
          durationLabel: '7m 25s',
          readinessPercent: 95,
          onImageGenerated: (bytes, path) async {
            generatedPng = bytes;
            savedPngPath = path;
          },
        ),
      );
      await tester.pumpAndSettle();

      final pngButtonFinder = find.byKey(const Key('share_result_png_button'));
      await tester.ensureVisible(pngButtonFinder);
      await tester.pumpAndSettle();

      await tester.runAsync(() async {
        await tester.tap(pngButtonFinder);
        for (int i = 0; i < 40 && generatedPng == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      });
      await tester.pump();
      await tester.pumpAndSettle();
      expect(generatedPng, isNotNull);
      expect(generatedPng!.length, greaterThan(100));
      if (savedPngPath != null) {
        final savedFile = File(savedPngPath!);
        expect(savedFile.existsSync(), isTrue);
        if (savedFile.existsSync()) {
          savedFile.deleteSync();
        }
      }
    });

    testWidgets(
        'ProfileScreen displays Ministry source disclaimer and clears all local progress/data after confirmation',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppSettingsNotifier.keyLanguageIndex: 0,
      });
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await ProgressRepository.instance.ensureInitialized();
        await ProgressRepository.instance.clearAllProgress(prefs: prefs);
        await ProgressRepository.instance.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: 101,
          isCorrect: true,
        );
        await ExamHistoryRepository.instance.recordAttempt(
          id: 'attempt_1',
          date: DateTime(2026, 11, 10),
          licenseCategory: 'B',
          score: 70,
          durationSeconds: 320,
          testIndex: -1,
          prefs: prefs,
        );
      });

      expect(
        ExamHistoryRepository.instance.getAttempts(licenseCategory: 'B'),
        hasLength(1),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('profile_legal_section_card')),
        350,
      );
      expect(find.text('Informacje prawne i dane'), findsOneWidget);
      expect(find.text('Źródło pytań egzaminacyjnych'), findsOneWidget);
      expect(
        find.textContaining('Ministerstwa Infrastruktury RP'),
        findsOneWidget,
      );

      final clearBtnFinder =
          find.byKey(const Key('profile_clear_all_data_button'));
      await tester.drag(find.byType(ListView).first, const Offset(0, -1800));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -1800));
      await tester.pumpAndSettle();
      await tester.ensureVisible(clearBtnFinder);
      await tester.pumpAndSettle();
      await tester.tap(clearBtnFinder);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Czy na pewno chcesz trwale usunąć historię egzaminów, postępy nauki, ulubione pytania, dziennik jazd oraz pliki offline?',
        ),
        findsOneWidget,
      );

      await tester.runAsync(() async {
        await tester.tap(find.text('Wyczyść'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(
        ExamHistoryRepository.instance.getAttempts(licenseCategory: 'B'),
        isEmpty,
      );
      expect(
        ProgressRepository.instance.getAnsweredCountForQuestions(
          'B',
          <int>[101],
        ),
        0,
      );
    });
  });
}
