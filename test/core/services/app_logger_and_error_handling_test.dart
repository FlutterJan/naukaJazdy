import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/profile/presentation/profile_screen.dart';
import 'package:nauka_jazdy/main.dart' as app_main;
import 'package:nauka_jazdy/shared/widgets/app_error_fallback.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    AppLogger.instance.resetForTest();
  });

  tearDown(() {
    AppLogger.instance.resetForTest();
  });

  group('AppLogger', () {
    test('caps stored log entries at maxEntries (200) using FIFO eviction', () {
      int tick = 0;
      final logger = AppLogger.detached(
        nowProvider: () =>
            DateTime.utc(2026, 11, 11, 12, 0).add(Duration(seconds: tick++)),
      );

      for (int i = 1; i <= 235; i++) {
        logger.info('EventTag', 'Log event #$i');
      }

      expect(logger.length, AppLogger.maxEntries);
      expect(logger.entries.length, 200);
      expect(logger.entries.first.message, 'Log event #36');
      expect(logger.entries.last.message, 'Log event #235');
    });

    test('strips PII (emails, phones, Bearer tokens, API keys) from logs and reports',
        () {
      final logger = AppLogger.detached(
        nowProvider: () => DateTime.utc(2026, 11, 11, 12, 30),
      );

      logger.error(
        'AuthSync',
        Exception(
          'Failed on 2026-11-11 for jan.kowalski@example.com phone +48 601 234 567 '
          'with Bearer secret_jwt_token_999 and AIzaSyD1234567890abcdefghijk',
        ),
        stackTrace: StackTrace.fromString(
          '#0 SyncService.call (jan.kowalski@example.com)\n'
          '#1 AuthClient (601-234-567)',
        ),
      );

      final entry = logger.entries.single;
      expect(entry.message, contains('2026-11-11'));
      expect(entry.message, isNot(contains('jan.kowalski@example.com')));
      expect(entry.message, isNot(contains('601 234 567')));
      expect(entry.message, isNot(contains('secret_jwt_token_999')));
      expect(entry.message, isNot(contains('AIzaSyD1234567890abcdefghijk')));
      expect(entry.message, contains('[EMAIL]'));
      expect(entry.message, contains('[PHONE]'));
      expect(entry.message, contains('Bearer [REDACTED]'));
      expect(entry.message, contains('[API_KEY]'));
      expect(entry.stackPreview, contains('[EMAIL]'));
      expect(entry.stackPreview, contains('[PHONE]'));

      final report = logger.buildDiagnosticReport(
        appVersion: '2.0.0+12',
        licenseCategory: 'B',
        languageCode: 'pl',
        notificationsEnabled: true,
        isOffline: false,
      );
      expect(report, contains('Wersja aplikacji: 2.0.0+12'));
      expect(report, contains('Kategoria: B | Język: pl'));
      expect(report, contains('Powiadomienia: ON | Sieć: ONLINE'));
      expect(report, contains('Liczba wpisów: 1 / 200'));
      expect(report, isNot(contains('jan.kowalski@example.com')));
      expect(report, isNot(contains('secret_jwt_token_999')));
    });
  });

  group('Global error handling & fallback widget', () {
    testWidgets(
        'configureGlobalErrorHandling wires FlutterError.onError, PlatformDispatcher.onError and ErrorWidget.builder',
        (tester) async {
      final originalOnError = FlutterError.onError;
      final originalPlatformOnError = PlatformDispatcher.instance.onError;
      final originalErrorWidgetBuilder = ErrorWidget.builder;

      addTearDown(() {
        FlutterError.onError = originalOnError;
        PlatformDispatcher.instance.onError = originalPlatformOnError;
        ErrorWidget.builder = originalErrorWidgetBuilder;
      });

      final testLogger = AppLogger.detached(
        nowProvider: () => DateTime.utc(2026, 11, 11, 13, 0),
      );
      bool presented = false;

      app_main.configureGlobalErrorHandling(
        logger: testLogger,
        fallbackPresentError: (_) {
          presented = true;
        },
      );

      FlutterError.onError!(
        FlutterErrorDetails(
          exception: StateError('Broken layout for anna@test.pl'),
          library: 'rendering library',
          context: ErrorDescription('during layout'),
          stack: StackTrace.current,
        ),
      );

      expect(presented, isTrue);
      expect(testLogger.length, 1);
      expect(testLogger.entries.first.level, AppLogLevel.error);
      expect(testLogger.entries.first.tag, 'rendering library');
      expect(testLogger.entries.first.message, contains('during layout'));
      expect(testLogger.entries.first.message, contains('[EMAIL]'));
      expect(testLogger.entries.first.message, isNot(contains('anna@test.pl')));

      final handledAsync = PlatformDispatcher.instance.onError!(
        StateError('Unhandled async failure Bearer top_secret_token'),
        StackTrace.current,
      );

      expect(handledAsync, isTrue);
      expect(testLogger.length, 2);
      expect(testLogger.entries.last.level, AppLogLevel.fatal);
      expect(testLogger.entries.last.tag, 'PlatformDispatcher');
      expect(testLogger.entries.last.message, contains('Bearer [REDACTED]'));
      expect(
        testLogger.entries.last.message,
        isNot(contains('top_secret_token')),
      );

      final fallbackWidget = ErrorWidget.builder(
        FlutterErrorDetails(exception: Exception('Render failed')),
      );
      expect(fallbackWidget, isA<AppFriendlyErrorWidget>());

      await tester.pumpWidget(MaterialApp(home: fallbackWidget));
      expect(
        find.byKey(const Key('global_friendly_error_widget')),
        findsOneWidget,
      );
      expect(
        find.text('Coś poszło nie tak – spróbuj odświeżyć ekran'),
        findsOneWidget,
      );
    });

    testWidgets(
        'AppFriendlyErrorWidget renders safely without Material/Directionality ancestors and without overflow at 1.8x text scale',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(375, 812));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      bool refreshTapped = false;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(375, 812),
            textScaler: TextScaler.linear(1.8),
          ),
          child: AppFriendlyErrorWidget(
            onRefreshPressed: () {
              refreshTapped = true;
            },
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('global_friendly_error_widget')),
        findsOneWidget,
      );
      expect(
        find.text('Coś poszło nie tak – spróbuj odświeżyć ekran'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('global_error_refresh_button')));
      await tester.pump();
      expect(refreshTapped, isTrue);
    });
  });

  group('ProfileScreen Diagnostyka section', () {
    testWidgets(
        'expands Diagnostyka section, shows log count, copies anonymized report and avoids overflow at 1.8x text scale',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(375, 812));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      AppLogger.instance.configureForTest(
        nowProvider: () => DateTime.utc(2026, 11, 11, 14, 0),
      );
      AppLogger.instance.info('ExamFlow', 'Started exam simulation');
      AppLogger.instance.error(
        'Network',
        Exception('Timeout for kursant@example.org'),
      );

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
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.8),
              ),
              child: child!,
            ),
            home: const ProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final diagnosticCardFinder = find.byKey(
        const Key('profile_diagnostics_section_card'),
      );
      await tester.scrollUntilVisible(
        diagnosticCardFinder,
        400,
        maxScrolls: 100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(diagnosticCardFinder, findsOneWidget);
      expect(
        find.byKey(const Key('profile_copy_diagnostic_report_button')),
        findsNothing,
      );

      await tester.ensureVisible(
        find.byKey(const Key('profile_diagnostics_expand_tile')),
      );
      await tester.tap(
        find.byKey(const Key('profile_diagnostics_expand_tile')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('profile_diagnostics_log_count_text')),
        findsOneWidget,
      );
      expect(
        find.text('Zarejestrowane zdarzenia: 2 / 200'),
        findsOneWidget,
      );
      final copyButtonFinder = find.byKey(
        const Key('profile_copy_diagnostic_report_button'),
      );
      expect(copyButtonFinder, findsOneWidget);

      await tester.scrollUntilVisible(
        copyButtonFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(copyButtonFinder);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(copiedClipboardText, isNotNull);
      expect(copiedClipboardText, contains('Started exam simulation'));
      expect(copiedClipboardText, contains('[EMAIL]'));
      expect(copiedClipboardText, isNot(contains('kursant@example.org')));
      expect(
        find.text('Skopiowano raport diagnostyczny do schowka.'),
        findsOneWidget,
      );
    });
  });
}
