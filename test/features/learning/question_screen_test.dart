import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/gratulacje.dart';
import 'package:nauka_jazdy/shared/widgets/question_accessibility_controls.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    T.aktualnyJezyk = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  List<QuestionModel> pickNoMediaQuestionsByPoints() {
    final all = QuestionRepository.instance.allQuestions
        .where((q) => q.mediaType == MediaType.none)
        .toList();
    final q3 = all.firstWhere((q) => q.points == 3);
    final q2 = all.firstWhere((q) => q.points == 2 && q.id != q3.id);
    final q1 = all.firstWhere(
      (q) => q.points == 1 && q.id != q3.id && q.id != q2.id,
    );
    return <QuestionModel>[q3, q2, q1];
  }

  group('QuestionScreen AppBar, WORD points, Grid Drawer, Bottom Bar & Swipe',
      () {
    testWidgets(
        'renders progress counter, linear indicator, WORD point badge colors (3/2/1 pkt), and updates on Prev/Next & Skip',
        (tester) async {
      await tester.runAsync(() async {
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      final picked = pickNoMediaQuestionsByPoints();
      final ids = picked.map((q) => q.id).toList();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: QuestionScreen(
            kategoriaPrawaJazdy: 1,
            index: const <int>[],
            questionIds: ids,
            akutlanyIndexPyt: 0,
            indexKategorii: 7,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Pytanie 1 / 3, pasek liniowy ~0.33, odznaka 3 pkt (czerwona WCAG).
      expect(find.text('Pytanie 1 / 3'), findsOneWidget);
      final LinearProgressIndicator bar1 = tester.widget(
        find.byKey(const Key('question_linear_progress')),
      );
      expect(bar1.value, closeTo(1 / 3, 0.02));

      expect(
        find.descendant(
          of: find.byKey(const Key('question_points_badge')),
          matching: find.text('3 pkt'),
        ),
        findsOneWidget,
      );
      final Text badge3Text = tester.widget(
        find.descendant(
          of: find.byKey(const Key('question_points_badge')),
          matching: find.text('3 pkt'),
        ),
      );
      expect(badge3Text.style?.color, const Color(0xFFB91C1C));

      // Przycisk Poprzednie nieaktywny na pierwszym pytaniu, opcja Pomiń aktywna przed odpowiedzią.
      final OutlinedButton prevOnFirst = tester.widget(
        find.byKey(const Key('question_prev_button')),
      );
      expect(prevOnFirst.onPressed, isNull);
      expect(find.text('Pomiń'), findsOneWidget);

      // Zaznaczenie odpowiedzi aktywuje przycisk "Następne pytanie".
      final firstQ = picked[0];
      await tester.tap(
        find.byKey(Key(firstQ.isYesNo ? 'yes_no_option_2' : 'abc_option_1')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Następne pytanie'), findsOneWidget);

      // Przejście do pytania 2 (2 pkt bursztynowa WCAG).
      await tester.tap(find.byKey(const Key('question_next_button')));
      await tester.pumpAndSettle();

      expect(find.text('Pytanie 2 / 3'), findsOneWidget);
      final LinearProgressIndicator bar2 = tester.widget(
        find.byKey(const Key('question_linear_progress')),
      );
      expect(bar2.value, closeTo(2 / 3, 0.02));

      final Text badge2Text = tester.widget(
        find.descendant(
          of: find.byKey(const Key('question_points_badge')),
          matching: find.text('2 pkt'),
        ),
      );
      expect(badge2Text.style?.color, const Color(0xFFB45309));

      // Przycisk Poprzednie jest teraz aktywny i cofa do 1/3.
      final OutlinedButton prevOnSecond = tester.widget(
        find.byKey(const Key('question_prev_button')),
      );
      expect(prevOnSecond.onPressed, isNotNull);

      // Przejście przez Pomiń do pytania 3 (1 pkt niebieska WCAG).
      await tester.tap(find.byKey(const Key('question_next_button')));
      await tester.pumpAndSettle();

      expect(find.text('Pytanie 3 / 3'), findsOneWidget);
      final Text badge1Text = tester.widget(
        find.descendant(
          of: find.byKey(const Key('question_points_badge')),
          matching: find.text('1 pkt'),
        ),
      );
      expect(badge1Text.style?.color, AppColors.primaryHover);

      // Cofnięcie przyciskiem Poprzednie -> wraca na pytanie 2 / 3.
      await tester.tap(find.byKey(const Key('question_prev_button')));
      await tester.pumpAndSettle();
      expect(find.text('Pytanie 2 / 3'), findsOneWidget);
    });

    testWidgets(
        'supports swipe left / right gestures between questions cleanly',
        (tester) async {
      await tester.runAsync(() async {
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      final picked = pickNoMediaQuestionsByPoints();
      final ids = picked.map((q) => q.id).toList();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: QuestionScreen(
            kategoriaPrawaJazdy: 1,
            index: const <int>[],
            questionIds: ids,
            akutlanyIndexPyt: 0,
            indexKategorii: 7,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pytanie 1 / 3'), findsOneWidget);

      // Swipe w lewo -> Pytanie 2 / 3
      await tester.drag(
        find.byKey(const Key('question_page_view')),
        const Offset(-450, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pytanie 2 / 3'), findsOneWidget);

      // Swipe w lewo -> Pytanie 3 / 3
      await tester.drag(
        find.byKey(const Key('question_page_view')),
        const Offset(-450, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pytanie 3 / 3'), findsOneWidget);

      // Swipe w prawo -> Pytanie 2 / 3
      await tester.drag(
        find.byKey(const Key('question_page_view')),
        const Offset(450, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pytanie 2 / 3'), findsOneWidget);
    });

    testWidgets(
        'question grid bottom sheet colors correct/wrong/unseen and jumps directly to chosen number',
        (tester) async {
      await tester.runAsync(() async {
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      final picked = pickNoMediaQuestionsByPoints();
      final ids = picked.map((q) => q.id).toList();

      // Wstępny stan w ProgressRepository:
      // #0 -> correct (zielone), #1 -> wrong (czerwone), #2 -> unseen (szare)
      await tester.runAsync(() async {
        await ProgressRepository.instance.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: ids[0],
          isCorrect: true,
        );
        await ProgressRepository.instance.recordQuestionAnswer(
          licenseCode: 'B',
          questionId: ids[1],
          isCorrect: false,
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: QuestionScreen(
            kategoriaPrawaJazdy: 1,
            index: const <int>[],
            questionIds: ids,
            akutlanyIndexPyt: 0,
            indexKategorii: 7,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('question_grid_button')));
      await tester.pumpAndSettle();

      expect(find.text('Pytania w dziale'), findsOneWidget);

      const colors = AppColorExtension.light;
      Material findGridMaterial(int index) {
        final inkWell = tester.widget<InkWell>(
          find.byKey(Key('question_grid_item_$index')),
        );
        expect(inkWell, isNotNull);
        return tester.widget<Material>(
          find.ancestor(
            of: find.byKey(Key('question_grid_item_$index')),
            matching: find.byType(Material),
          ).first,
        );
      }

      expect(findGridMaterial(0).color, colors.successSurface);
      expect(findGridMaterial(1).color, colors.errorSurface);
      expect(findGridMaterial(2).color, colors.surfaceElevated);

      // Kliknięcie numeru 3 przenosi bezpośrednio do pytania 3 / 3.
      await tester.tap(find.byKey(const Key('question_grid_item_2')));
      await tester.pumpAndSettle();

      expect(find.text('Pytania w dziale'), findsNothing);
      expect(find.text('Pytanie 3 / 3'), findsOneWidget);
    });

    testWidgets(
        'finishing the last question navigates to Koniec and renders without overflow on 360px phones',
        (tester) async {
      await tester.runAsync(() async {
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      final picked = pickNoMediaQuestionsByPoints();
      final lastQ = picked.first;

      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: QuestionScreen(
            kategoriaPrawaJazdy: 1,
            index: const <int>[],
            questionIds: <int>[lastQ.id],
            akutlanyIndexPyt: 0,
            indexKategorii: 7,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Poprzednie'), findsOneWidget);
      expect(find.text('Wyjaśnij'), findsOneWidget);
      expect(find.text('Zakończ'), findsOneWidget);

      await tester.tap(
        find.byKey(Key(lastQ.isYesNo ? 'yes_no_option_2' : 'abc_option_1')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Zakończ dział'), findsOneWidget);
      await tester.tap(find.byKey(const Key('question_next_button')));
      await tester.pumpAndSettle();

      expect(find.byType(Koniec), findsOneWidget);
    });

    testWidgets(
        'respects disableAnimations (reduceMotion) on Prev/Next, progress bar, post-answer sections, and bottom bar',
        (tester) async {
      await tester.runAsync(() async {
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      final picked = pickNoMediaQuestionsByPoints();
      final ids = picked.map((q) => q.id).toList();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: QuestionScreen(
              kategoriaPrawaJazdy: 1,
              index: const <int>[],
              questionIds: ids,
              akutlanyIndexPyt: 0,
              indexKategorii: 7,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pasek postępu i dolny pasek używają Duration.zero przy reduceMotion.
      final TweenAnimationBuilder<double> progressTween = tester.widget(
        find.byType(TweenAnimationBuilder<double>).first,
      );
      expect(progressTween.duration, Duration.zero);

      final AnimatedContainer bottomBarContainer = tester.widget(
        find.byType(AnimatedContainer).first,
      );
      expect(bottomBarContainer.duration, Duration.zero);

      // Odpowiedź otwiera sekcję wyjaśnień bez opóźnień animacji.
      final firstQ = picked[0];
      final optionFinder = find.byKey(
        Key(firstQ.isYesNo ? 'yes_no_option_2' : 'abc_option_1'),
      );
      await tester.ensureVisible(optionFinder);
      await tester.pumpAndSettle();
      await tester.tap(optionFinder);
      await tester.pump();
      expect(find.byKey(const Key('exam_explanation_card')), findsOneWidget);

      // Następne i Poprzednie przeskakują natychmiastowo przez jumpToPage.
      await tester.tap(find.byKey(const Key('question_next_button')));
      await tester.pump();
      expect(find.text('Pytanie 2 / 3'), findsOneWidget);

      await tester.tap(find.byKey(const Key('question_prev_button')));
      await tester.pump();
      expect(find.text('Pytanie 1 / 3'), findsOneWidget);
    });
  });

  group('PjmPipOverlay entrance & edge docking', () {
    testWidgets(
        'animates scale 0.94 -> 1.0 on entrance and docks smoothly to nearest horizontal edge after drag',
        (tester) async {
      const clips = <PjmClipSpec>[
        PjmClipSpec(
          target: PjmClipTarget.question,
          labelKey: 'Pytanie',
          fileName: 'pjm_sample.mp4',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 700,
              child: PjmPipOverlay(
                clips: clips,
                selectedIndex: 0,
                onSelectClip: (_) {},
                onClose: () {},
                videoSurfaceBuilder: (_) => const ColoredBox(
                  color: Colors.black,
                ),
              ),
            ),
          ),
        ),
      );

      // Na starcie animacja wejścia zaczyna od skali 0.94.
      final ScaleTransition scaleTransition = tester.widget(
        find.descendant(
          of: find.byType(PjmPipOverlay),
          matching: find.byType(ScaleTransition),
        ),
      );
      expect(scaleTransition.scale.value, closeTo(0.94, 0.01));

      await tester.pumpAndSettle();
      expect(scaleTransition.scale.value, closeTo(1.0, 0.001));

      // Domyślnie zadokowane przy prawej krawędzi; po przeciągnięciu w lewo i puszczeniu dokuje do lewej (margin = 12).
      final AnimatedPositioned initialPos = tester.widget(
        find.descendant(
          of: find.byType(PjmPipOverlay),
          matching: find.byType(AnimatedPositioned),
        ),
      );
      expect(initialPos.left, greaterThan(100));

      await tester.drag(
        find.byKey(const Key('pjm_pip_drag_handle')),
        const Offset(-260, -120),
      );
      await tester.pumpAndSettle();

      final AnimatedPositioned dockedLeft = tester.widget(
        find.descendant(
          of: find.byType(PjmPipOverlay),
          matching: find.byType(AnimatedPositioned),
        ),
      );
      expect(dockedLeft.left, 12.0);
    });

    testWidgets('PjmPipOverlay skips entrance and docking animations when disableAnimations is true',
        (tester) async {
      const clips = <PjmClipSpec>[
        PjmClipSpec(
          target: PjmClipTarget.question,
          labelKey: 'Pytanie',
          fileName: 'pjm_sample.mp4',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: SizedBox(
                width: 400,
                height: 700,
                child: PjmPipOverlay(
                  clips: clips,
                  selectedIndex: 0,
                  onSelectClip: (_) {},
                  onClose: () {},
                  videoSurfaceBuilder: (_) => const ColoredBox(
                    color: Colors.black,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final ScaleTransition scaleTransition = tester.widget(
        find.descendant(
          of: find.byType(PjmPipOverlay),
          matching: find.byType(ScaleTransition),
        ),
      );
      expect(scaleTransition.scale.value, 1.0);

      final AnimatedPositioned pos = tester.widget(
        find.descendant(
          of: find.byType(PjmPipOverlay),
          matching: find.byType(AnimatedPositioned),
        ),
      );
      expect(pos.duration, Duration.zero);
    });
  });
}
