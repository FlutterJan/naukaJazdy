import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_car_pass_qr_screen.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  OskStudentCourseProgress buildInProgressProgress() {
    return const OskStudentCourseProgress(
      studentFullName: 'Anna Nowak',
      pkkNumber: '99887766554433221100',
      oskSchoolName: 'OSK Bezpieczna Droga Warszawa',
      oskAccessCode: 'OSK-WAW-2026',
      moduleQuizBestScores: <int, int>{
        1: 90,
        2: 85,
        3: 80,
      },
    );
  }

  OskStudentCourseProgress buildApprovedProgress() {
    final Map<int, int> allModulesPassed = <int, int>{
      for (int i = 1; i <= 15; i++) i: 90,
    };
    return OskStudentCourseProgress(
      studentFullName: 'Jan Kowalski',
      pkkNumber: '12345678901234567890',
      oskSchoolName: 'OSK Mistrz Kierownicy Kraków',
      oskAccessCode: 'OSK-KRK-2026',
      moduleQuizBestScores: allModulesPassed,
      internalExamAttempts: <OskInternalExamAttemptRecord>[
        OskInternalExamAttemptRecord(
          attemptId: 'att-pass-2026',
          attemptedAt: DateTime(2026, 6, 15, 11, 20),
          score: 72,
          maxScore: 74,
          durationSeconds: 820,
          questions: const <OskInternalExamQuestionRecord>[
            OskInternalExamQuestionRecord(
              questionId: 101,
              officialNumber: 101,
              officialQuestionCode: 'D-101',
              points: 2,
              selectedAnswer: 'A',
              correctAnswer: 'B',
              isCorrect: false,
            ),
          ],
        ),
      ],
    );
  }

  Future<Widget> buildTestHarness({
    required OskStudentCourseProgress progress,
    required int topTrapsMastered,
    required int unresolvedMistakes,
    required DateTime initialNow,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        oskCourseProgressProvider.overrideWith(
          () => _StaticOskProgressNotifier(progress),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: OskCarPassQrScreen(
          topTrapsMasteredOverride: topTrapsMastered,
          unresolvedMistakesOverride: unresolvedMistakes,
          initialNow: initialNow,
        ),
      ),
    );
  }

  testWidgets(
    'wyświetla pomarańczową tarczę w toku, brakujące etapy, zegar live i QR przed zaliczeniem',
    (WidgetTester tester) async {
      final Widget app = await buildTestHarness(
        progress: buildInProgressProgress(),
        topTrapsMastered: 35,
        unresolvedMistakes: 4,
        initialNow: DateTime(2026, 11, 22, 13, 34, 5),
      );

      await tester.pumpWidget(app);
      await tester.pump();

      expect(
        find.textContaining('SZKOLENIE TEORETYCZNE W TOKU – BRAKUJE 4 ETAPÓW'),
        findsOneWidget,
      );
      expect(find.text('Anna Nowak'), findsOneWidget);
      expect(find.text('Kat. B'), findsOneWidget);
      expect(find.text('OSK Bezpieczna Droga Warszawa'), findsNWidgets(2));
      expect(find.text('3 / 15 modułów (6h / 30h lekcyjnych)'), findsOneWidget);
      expect(find.text('35 / 100 (wymagane 80)'), findsOneWidget);
      expect(find.byKey(const Key('car_pass_missing_stages_card')),
          findsOneWidget);
      expect(find.byKey(const Key('car_pass_qr_view')), findsOneWidget);
      expect(find.byKey(const Key('car_pass_sha256_badge')), findsOneWidget);
      expect(find.textContaining('SHA-256: '), findsOneWidget);
      expect(
        find.text('Wskazówka AI dla Instruktora na 1. jazdę'),
        findsOneWidget,
      );

      // Zegar czasu rzeczywistego co do sekundy aktualizuje się po 1 sekundzie.
      expect(find.text('13:34:05'), findsOneWidget);
      expect(find.text('22.11.2026'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('13:34:06'), findsOneWidget);
    },
  );

  testWidgets(
    'wyświetla zieloną tarczę dopuszczenia, 15/15 modułów, wynik 72/74 pkt (ZDANY), protokół i 3 wskazówki AI po zaliczeniu',
    (WidgetTester tester) async {
      final Widget app = await buildTestHarness(
        progress: buildApprovedProgress(),
        topTrapsMastered: 85,
        unresolvedMistakes: 0,
        initialNow: DateTime(2026, 11, 22, 14, 0, 0),
      );

      await tester.pumpWidget(app);
      await tester.pump();

      expect(
        find.textContaining(
          'DOPUSZCZONY DO JAZD PRAKTYCZNYCH – TEORIA ZALICZONA',
        ),
        findsOneWidget,
      );
      expect(find.text('Jan Kowalski'), findsOneWidget);
      expect(find.text('Kat. B'), findsOneWidget);
      expect(find.text('OSK Mistrz Kierownicy Kraków'), findsNWidgets(2));
      expect(find.text('15 / 15 modułów (30h lekcyjnych)'), findsOneWidget);
      expect(find.text('Zaliczono (85 / 100)'), findsOneWidget);
      expect(find.text('72 / 74 pkt (ZDANY)'), findsOneWidget);
      expect(
        find.byKey(const Key('car_pass_protocol_meta')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Protokół: OSK-PROT-20260615-B-'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('car_pass_missing_stages_card')),
        findsNothing,
      );
      expect(find.byKey(const Key('car_pass_qr_view')), findsOneWidget);
      expect(find.byKey(const Key('car_pass_sha256_badge')), findsOneWidget);
      expect(
        find.text('Wskazówka AI dla Instruktora na 1. jazdę'),
        findsOneWidget,
      );
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    },
  );
}

class _StaticOskProgressNotifier extends OskCourseProgressNotifier {
  final OskStudentCourseProgress _initial;
  _StaticOskProgressNotifier(this._initial);

  @override
  OskStudentCourseProgress build() => _initial;
}
