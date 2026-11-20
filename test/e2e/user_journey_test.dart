import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/connectivity_service.dart';
import 'package:nauka_jazdy/core/services/quick_actions_service.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/exam_history_repository.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/ai_instructor_sheet.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_hub_screen.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/features/onboarding/onboarding_screen.dart';
import 'package:nauka_jazdy/features/paywall/paywall_screen.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';
import 'package:nauka_jazdy/features/profile/presentation/profile_screen.dart';
import 'package:nauka_jazdy/features/saved/review_center_screen.dart';
import 'package:nauka_jazdy/kategorie.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:nauka_jazdy/shared/widgets/explanation_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

final List<int> _kValid1x1PngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

class _E2ePngHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _FakePngHttpClient();
  }
}

class _FakePngHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Duration? connectionTimeout;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  int? maxConnectionsPerHost;

  @override
  String? userAgent;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async =>
      _FakePngHttpClientRequest(url);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakePngHttpClientRequest(url);

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakePngHttpClientRequest implements HttpClientRequest {
  @override
  final Uri uri;

  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  _FakePngHttpClientRequest(this.uri);

  @override
  Future<HttpClientResponse> close() async => _FakePngHttpClientResponse();

  @override
  void add(List<int> data) {}

  @override
  Future<void> addStream(Stream<List<int>> stream) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakePngHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  @override
  int get statusCode => HttpStatus.ok;

  @override
  int get contentLength => _kValid1x1PngBytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  HttpHeaders get headers => _FakeHttpHeaders();

  @override
  bool get isRedirect => false;

  @override
  bool get persistentConnection => false;

  @override
  String get reasonPhrase => 'OK';

  @override
  List<RedirectInfo> get redirects => const <RedirectInfo>[];

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_kValid1x1PngBytes).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpHeaders implements HttpHeaders {
  @override
  List<String>? operator [](String name) => null;

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  String? value(String name) => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Future<void> _pumpFrames(
  WidgetTester tester, {
  int count = 4,
  Duration step = const Duration(milliseconds: 120),
}) async {
  for (int i = 0; i < count; i++) {
    await tester.pump(step);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  HttpOverrides? previousHttpOverrides;
  late Directory tempDir;

  setUpAll(() async {
    previousHttpOverrides = HttpOverrides.current;
    HttpOverrides.global = _E2ePngHttpOverrides();
    final fontLoader = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/Inter.ttf'))
      ..addFont(rootBundle.load('assets/Inter-Italic.ttf'));
    await fontLoader.load();
  });

  tearDownAll(() {
    HttpOverrides.global = previousHttpOverrides;
  });

  setUp(() async {
    T.aktualnyJezyk = 0;
    AppLogger.instance.clear();
    QuickActionsService.resetForTest();
    ExamHistoryRepository.instance.resetCache();

    tempDir = Directory.systemTemp.createTempSync('e2e_user_journey_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall call) async => tempDir.path,
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      null,
    );
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
    QuickActionsService.resetForTest();
  });

  Future<SharedPreferences> bootstrapEnvironment(
    WidgetTester tester, {
    required Map<String, Object> initialPrefs,
  }) async {
    SharedPreferences.setMockInitialValues(initialPrefs);
    late SharedPreferences prefs;
    await tester.runAsync(() async {
      prefs = await SharedPreferences.getInstance();
      await QuestionRepository.instance.ensureInitialized();
      await ProgressRepository.instance.ensureInitialized();
      await ProgressRepository.instance.clearAllProgress(prefs: prefs);
      await RoadSignRepository.instance.ensureInitialized();
      ExamHistoryRepository.instance.syncFromPrefs(prefs);
      SubscriptionService.instance.configure(
        prefs: prefs,
        gateway: SimulatedSubscriptionBillingGateway(prefs: prefs),
      );
      await ConnectivityService.instance.initialize();
    });
    return prefs;
  }

  Widget buildApp({
    required SharedPreferences prefs,
  }) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        subscriptionBillingGatewayProvider.overrideWithValue(
          SimulatedSubscriptionBillingGateway(prefs: prefs),
        ),
      ],
      child: const MyApp(),
    );
  }

  group('End-to-End User Journeys (MyApp + GoRouter)', () {
    testWidgets(
      'Scenario 1 (Nowy Kursant): first launch onboarding (PL + Kat. B + exam date) -> Dashboard Kat. B counter -> Znaki ostrzegawcze (wrong + right + explanation + favorite) -> Review Center',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final prefs = await bootstrapEnvironment(
          tester,
          initialPrefs: <String, Object>{},
        );

        await tester.pumpWidget(buildApp(prefs: prefs));
        await tester.pumpAndSettle();

        // 1. Pierwsze uruchomienie -> Onboarding (Krok 1: PL + Kat. B)
        expect(find.byType(OnboardingScreen), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('onboarding_lang_pl')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey('onboarding_license_B')),
        );
        await tester.tap(find.byKey(const ValueKey('onboarding_license_B')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('onboarding_next_button')));
        await tester.pumpAndSettle();

        // Krok 2: ustawienie daty egzaminu w WORD w kalendarzu
        expect(find.text('Kiedy masz egzamin w WORD?'), findsOneWidget);
        await tester.tap(find.byKey(const Key('onboarding_pick_exam_date')));
        await tester.pumpAndSettle();
        expect(find.byType(DatePickerDialog), findsOneWidget);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        // Dialog zgody na powiadomienia otwiera się automatycznie po ustawieniu daty egzaminu
        expect(
          find.byKey(const Key('notification_pre_permission_dialog')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const Key('notification_pre_prompt_later_button')),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Wybrano:'), findsOneWidget);

        await tester.tap(find.byKey(const Key('onboarding_next_button')));
        await tester.pumpAndSettle();

        // Krok 3: finalizacja i wejście na Dashboard
        await tester.tap(find.byKey(const Key('onboarding_finish_button')));
        await tester.pumpAndSettle();

        expect(find.byType(DashboardScreen), findsOneWidget);
        expect(prefs.getBool('onboarding_completed'), isTrue);

        final int totalBCount =
            QuestionRepository.instance.getAllQuestionsForLicense('B').length;
        expect(find.text('0 / $totalBCount pytań'), findsOneWidget);

        // 2. Przejście do Nauki działami i wejście w „Znaki ostrzegawcze”
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('Nauka'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(Kategorie), findsOneWidget);
        expect(find.text('Znaki ostrzegawcze'), findsOneWidget);

        final categoryQuestions = QuestionRepository.instance
            .getQuestionsForThematicCategory(0, 'B');
        expect(categoryQuestions.length, greaterThanOrEqualTo(2));
        final QuestionModel qWrong = categoryQuestions[0];
        final QuestionModel qRight = categoryQuestions[1];

        await tester.tap(find.byKey(const ValueKey('category_item_0')));
        await _pumpFrames(tester, count: 5);
        expect(find.byType(QuestionScreen), findsOneWidget);

        // 3a. Pytanie 1: odpowiedź BŁĘDNA -> wyświetlenie karty wyjaśnienia
        Finder optionFinderFor(QuestionModel q, {required bool chooseCorrect}) {
          if (q.isYesNo) {
            final bool correctIsTak = q.correctAnswer == 'Tak';
            final int optionVal = (chooseCorrect ? correctIsTak : !correctIsTak)
                ? 2
                : 1;
            return find.byKey(ValueKey('yes_no_option_$optionVal'));
          }
          final int correctNum = switch (q.correctAnswer.trim().toUpperCase()) {
            'A' => 1,
            'B' => 2,
            _ => 3,
          };
          final int pickedNum = chooseCorrect
              ? correctNum
              : ((correctNum % 3) + 1);
          return find.byKey(ValueKey('abc_option_$pickedNum'));
        }

        final wrongBtn = optionFinderFor(qWrong, chooseCorrect: false);
        await tester.ensureVisible(wrongBtn);
        await tester.tap(wrongBtn);
        await _pumpFrames(tester, count: 4);

        expect(find.byKey(const Key('exam_explanation_card')), findsOneWidget);
        expect(
          find.textContaining('Błędna odpowiedź'),
          findsOneWidget,
        );

        // Przejście do kolejnego pytania („Następne pytanie”)
        await tester.tap(find.text('Następne pytanie'));
        await _pumpFrames(tester, count: 5);

        // 3b. Pytanie 2: odpowiedź POPRAWNA -> karta wyjaśnienia + dodanie do ulubionych
        final rightBtn = optionFinderFor(qRight, chooseCorrect: true);
        await tester.ensureVisible(rightBtn);
        await tester.tap(rightBtn);
        await _pumpFrames(tester, count: 4);

        expect(find.byKey(const Key('exam_explanation_card')), findsOneWidget);
        expect(find.textContaining('✓ Dobrze!'), findsOneWidget);

        await tester.tap(find.byKey(const Key('question_favorite_button')));
        await _pumpFrames(tester, count: 3);

        // 4. Powrót na Dashboard i otwarcie Centrum Powtórek („Zapisanych / Powtórek”)
        await tester.tap(find.byIcon(Icons.arrow_back_ios).first);
        await _pumpFrames(tester, count: 4);
        expect(find.byType(Kategorie), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('Start'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(DashboardScreen), findsOneWidget);

        await tester.ensureVisible(find.text('Powtórka Błędów i Zapisane'));
        await tester.tap(find.text('Powtórka Błędów i Zapisane'));
        await tester.pumpAndSettle();
        expect(find.byType(ReviewCenterScreen), findsOneWidget);

        // Sprawdzenie błędnego pytania w zakładce „Moje Błędy”
        final mistakesTabInk = find
            .ancestor(
              of: find.byKey(const Key('review_tab_mistakes')),
              matching: find.byType(InkWell),
            )
            .first;
        await tester.ensureVisible(mistakesTabInk);
        await tester.tap(mistakesTabInk);
        await tester.pumpAndSettle();
        expect(
          find.byKey(Key('mistake_question_card_${qWrong.id}')),
          findsOneWidget,
        );

        // Sprawdzenie ulubionego pytania w zakładce „Ulubione”
        final favoritesTabInk = find
            .ancestor(
              of: find.byKey(const Key('review_tab_favorites')),
              matching: find.byType(InkWell),
            )
            .first;
        await tester.ensureVisible(favoritesTabInk);
        await tester.tap(favoritesTabInk);
        await tester.pumpAndSettle();
        expect(
          find.byKey(Key('favorite_question_card_${qRight.id}')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Scenario 2 (Symulacja Egzaminu WORD): start random 32-question exam -> timer simulation -> finish -> exact score/74 on ExamResultsScreen -> A/B/C details with explanation',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final prefs = await bootstrapEnvironment(
          tester,
          initialPrefs: <String, Object>{
            'onboarding_completed': true,
            'kategoriaIndex': LicenseCategory.b.legacyIndex,
            'jezykIndex': AppLanguage.pl.legacyIndex,
          },
        );

        await tester.pumpWidget(buildApp(prefs: prefs));
        await tester.pumpAndSettle();
        expect(find.byType(DashboardScreen), findsOneWidget);

        // Przejście do zakładki Testy i uruchomienie losowego egzaminu 32 pytań WORD
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('Testy'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ExamHubScreen), findsOneWidget);

        await tester.tap(find.byKey(const Key('word_random_exam_start_button')));
        await _pumpFrames(tester, count: 5);
        expect(find.byType(ExamQuestionScreen), findsOneWidget);

        // Symulacja upływu czasu na zegarze egzaminacyjnym (jeśli pytanie nie pauzuje buforem wideo/brak pluginu video)
        await tester.pump(const Duration(seconds: 2));

        int expectedScore = 0;
        QuestionModel? specializedSampleQuestion;

        for (int i = 0; i < 32; i++) {
          expect(find.byType(ExamQuestionScreen), findsOneWidget);

          final Finder idFinder = find.textContaining('ID: #');
          expect(idFinder, findsOneWidget);
          final String idText = tester.widget<Text>(idFinder).data ?? '';
          final int qId =
              int.parse(RegExp(r'ID: #(\d+)').firstMatch(idText)!.group(1)!);
          final QuestionModel currentQ =
              QuestionRepository.instance.getQuestionById(qId)!;

          if (i < 20) {
            expect(
              find.text('Część Podstawowa • Pytanie ${i + 1} / 32'),
              findsOneWidget,
            );
            // Wybieramy odpowiedź na przemian poprawną i stałą „Tak”, aby zweryfikować różne wyniki.
            final bool pickTak = i.isEven ? (currentQ.correctAnswer == 'Tak') : true;
            final int yesNoVal = pickTak ? 2 : 1;
            if ((pickTak && currentQ.correctAnswer == 'Tak') ||
                (!pickTak && currentQ.correctAnswer == 'Nie')) {
              expectedScore += currentQ.points;
            }
            final optionBtn = find.byKey(ValueKey('yes_no_option_$yesNoVal'));
            await tester.ensureVisible(optionBtn);
            await tester.tap(optionBtn);
          } else {
            expect(
              find.text('Część Specjalistyczna • Pytanie ${i + 1} / 32'),
              findsOneWidget,
            );
            specializedSampleQuestion ??= currentQ;
            if (currentQ.correctAnswer.trim().toUpperCase() == 'A') {
              expectedScore += currentQ.points;
            }
            final optionBtn = find.byKey(const ValueKey('abc_option_1'));
            await tester.ensureVisible(optionBtn);
            await tester.tap(optionBtn);
          }

          await tester.pump();
          final nextBtn = find.byKey(const Key('exam_next_button'));
          await tester.ensureVisible(nextBtn);
          await tester.tap(nextBtn);
          await _pumpFrames(
            tester,
            count: 8,
            step: const Duration(milliseconds: 80),
          );
        }

        // Po 32 pytaniach -> ExamResultsScreen z dokładnie policzonym wynikiem `score / 74`
        expect(find.byType(ExamResultsScreen), findsOneWidget);
        final scoreText = tester.widget<Text>(
          find.byKey(const Key('exam_result_ring_score')),
        );
        expect(scoreText.data, '$expectedScore / 74');

        // Otwarcie szczegółów pierwszego pytania specjalistycznego A/B/C (karta #21)
        final allFilter = find.byKey(const Key('exam_filter_all'));
        await tester.ensureVisible(allFilter);
        await tester.tap(allFilter);
        await _pumpFrames(tester, count: 3);

        final card21 = find.byKey(const Key('exam_report_question_card_21'));
        final card21Header = find.descendant(
          of: card21,
          matching: find.textContaining('Pytanie 21'),
        );
        await tester.ensureVisible(card21Header);
        await tester.pumpAndSettle();
        await tester.tap(card21Header);
        await _pumpFrames(tester, count: 6);

        expect(
          find.byKey(const Key('exam_question_details_sheet')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('exam_sheet_question_text')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('exam_sheet_option_A')), findsOneWidget);
        expect(find.byKey(const Key('exam_sheet_option_B')), findsOneWidget);
        expect(find.byKey(const Key('exam_sheet_option_C')), findsOneWidget);
        expect(find.byType(ExamExplanationCard), findsOneWidget);
        if (specializedSampleQuestion != null &&
            specializedSampleQuestion.explanationPl.trim().isNotEmpty) {
          expect(
            find.textContaining(specializedSampleQuestion.explanationPl.trim()),
            findsWidgets,
          );
        }
      },
    );

    testWidgets(
      'Scenario 3 (Monetyzacja): locked PRO category triggers PaywallScreen (7,99 PLN/mies.) -> simulated purchase unlocks PRO immediately -> restore preserves access',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // Symulujemy wyczerpanie 5 darmowych pytań podglądowych w zablokowanym dziale PRO #3.
        final prefs = await bootstrapEnvironment(
          tester,
          initialPrefs: <String, Object>{
            'onboarding_completed': true,
            'kategoriaIndex': LicenseCategory.b.legacyIndex,
            'jezykIndex': AppLanguage.pl.legacyIndex,
          },
        );
        final lockedCatQuestions =
            QuestionRepository.instance.getQuestionsForThematicCategory(3, 'B');
        expect(lockedCatQuestions.length, greaterThanOrEqualTo(5));
        await tester.runAsync(() async {
          for (int i = 0; i < 5; i++) {
            await ProgressRepository.instance.recordQuestionAnswer(
              licenseCode: 'B',
              questionId: lockedCatQuestions[i].id,
              isCorrect: true,
            );
            await SubscriptionService.instance
                .recordLockedCategoryQuestionAnswered(
              categoryIndex: 3,
              questionId: lockedCatQuestions[i].id,
            );
          }
        });

        await tester.pumpWidget(buildApp(prefs: prefs));
        await tester.pumpAndSettle();

        // Wejście w zakładkę Nauka -> widoczna kłódka PRO na dziale #3
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('Nauka'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(Kategorie), findsOneWidget);

        final lockedCategoryCard = find.byKey(const ValueKey('category_item_3'));
        await tester.ensureVisible(lockedCategoryCard);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('category_pro_lock_3')), findsOneWidget);

        // Próba wejścia w zablokowany dział PRO -> PaywallScreen z planem 7,99 PLN / mies.
        await tester.tap(lockedCategoryCard);
        await tester.pumpAndSettle();
        expect(find.byType(PaywallScreen), findsOneWidget);
        expect(find.text('7,99 PLN / mies.'), findsOneWidget);

        // Wybór planu miesięcznego i symulowany zakup
        await tester.tap(find.byKey(const Key('paywall_plan_monthly')));
        await tester.pumpAndSettle();
        expect(find.text('Aktywuj PRO • 7,99 PLN / mies.'), findsOneWidget);

        await tester.tap(find.byKey(const Key('paywall_purchase_cta')));
        await tester.pumpAndSettle();

        // Paywall zamyka się automatycznie, kłódki PRO znikają, a dział #3 otwiera się natychmiast.
        expect(find.byType(PaywallScreen), findsNothing);
        expect(SubscriptionService.instance.state.isProUser, isTrue);
        expect(find.byKey(const Key('category_pro_lock_3')), findsNothing);

        await tester.tap(find.byKey(const ValueKey('category_item_3')));
        await _pumpFrames(tester, count: 4);
        expect(find.byType(QuestionScreen), findsOneWidget);

        // AI Instruktor PRO otwiera się natychmiast bez paywalla
        await tester.tap(find.byKey(const Key('question_ask_ai_button')));
        await _pumpFrames(tester, count: 4);
        expect(find.byType(AiInstructorSheet), findsOneWidget);
        Navigator.of(tester.element(find.byType(AiInstructorSheet))).pop();
        await _pumpFrames(tester, count: 4);

        // Powrót z działu -> weryfikacja Przywracania Zakupów w Profilu
        await tester.tap(find.byIcon(Icons.arrow_back_ios).first);
        await _pumpFrames(tester, count: 4);

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('Profil'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ProfileScreen), findsOneWidget);
        expect(find.textContaining('PRO'), findsWidgets);

        // Symulacja wygaśnięcia lokalnego statusu PRO i przywrócenia zakupu z historii bramek
        final container = ProviderScope.containerOf(
          tester.element(find.byType(ProfileScreen)),
        );
        await tester.runAsync(() async {
          await SubscriptionService.instance.setSimulatedProUser(false);
        });
        await tester.pumpAndSettle();
        expect(container.read(subscriptionProvider).isProUser, isFalse);

        await tester.tap(find.text('Nauka Jazdy PRO'));
        await tester.pumpAndSettle();
        expect(find.byType(PaywallScreen), findsOneWidget);

        final restoreBtn = find.byKey(const Key('paywall_restore_button'));
        await tester.ensureVisible(restoreBtn);
        await tester.tap(restoreBtn);
        await tester.pumpAndSettle();

        expect(find.byType(PaywallScreen), findsNothing);
        expect(container.read(subscriptionProvider).isProUser, isTrue);
      },
    );
  });
}
