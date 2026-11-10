import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppHeader', () {
    testWidgets(
        'renders 40x40 iOS back button, title, optional subtitle and right actions',
        (tester) async {
      var backTapped = 0;
      var actionTapped = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            appBar: AppHeader(
              title: 'Pierwszeństwo przejazdu',
              subtitle: 'Kategoria B • 12/40',
              onBackPressed: () => backTapped++,
              actions: [
                IconButton(
                  key: const Key('bookmark_action'),
                  onPressed: () => actionTapped++,
                  icon: const Icon(CupertinoIcons.bookmark),
                ),
              ],
            ),
            body: const SizedBox.shrink(),
          ),
        ),
      );

      expect(find.text('Pierwszeństwo przejazdu'), findsOneWidget);
      expect(find.text('Kategoria B • 12/40'), findsOneWidget);

      final chevronFinder = find.byIcon(CupertinoIcons.chevron_left);
      expect(chevronFinder, findsOneWidget);

      final backButtonBox = tester.widget<SizedBox>(
        find
            .ancestor(
              of: chevronFinder,
              matching: find.byType(SizedBox),
            )
            .first,
      );
      expect(backButtonBox.width, 40);
      expect(backButtonBox.height, 40);

      final backDecoratedBox = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: chevronFinder,
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final backDecoration = backDecoratedBox.decoration as BoxDecoration;
      expect(backDecoration.color, AppColors.lightCard);
      expect(
        backDecoration.border,
        Border.all(color: AppColors.lightBorder, width: 1),
      );

      await tester.tap(chevronFinder);
      await tester.pumpAndSettle();
      expect(backTapped, 1);

      await tester.tap(find.byKey(const Key('bookmark_action')));
      await tester.pumpAndSettle();
      expect(actionTapped, 1);
    });

    testWidgets('pops GoRouter stack automatically when onBackPressed is null',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => context.push('/details'),
                  child: const Text('Dalej'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/details',
            builder: (context, state) => const Scaffold(
              appBar: AppHeader(title: 'Szczegóły'),
              body: Center(child: Text('Ekran szczegółów')),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.darkTheme,
          routerConfig: router,
        ),
      );

      await tester.tap(find.text('Dalej'));
      await tester.pumpAndSettle();
      expect(find.text('Ekran szczegółów'), findsOneWidget);

      await tester.tap(find.byIcon(CupertinoIcons.chevron_left));
      await tester.pumpAndSettle();
      expect(find.text('Dalej'), findsOneWidget);
      expect(find.text('Ekran szczegółów'), findsNothing);
    });

    testWidgets('hides back button cleanly when showBackButton is false',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Column(
              children: [
                AppHeader(
                  title: 'Statystyki',
                  showBackButton: false,
                  centerTitle: true,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Statystyki'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.chevron_left), findsNothing);
    });
  });
}

