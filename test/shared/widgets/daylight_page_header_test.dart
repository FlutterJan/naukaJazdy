import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';
import 'package:nauka_jazdy/shared/widgets/daylight_page_header.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DaylightPageHeader', () {
    testWidgets(
      'renderuje Light Mode (tło card, dolna linia border), przycisk powrotu, status i brak okruszków na mobile (< 768 px)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(375, 812);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        int backCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            themeMode: ThemeMode.light,
            home: Scaffold(
              body: Column(
                children: <Widget>[
                  DaylightPageHeader(
                    key: const Key('page_header'),
                    title: 'B-20 STOP',
                    subtitle: 'Znak zakazu zatrzymywania przed skrzyżowaniem',
                    statusLabel: 'PoRD 2026',
                    statusIcon: Icons.verified_rounded,
                    onBackPressed: () => backCount++,
                    breadcrumbs: <DaylightBreadcrumbItem>[
                      DaylightBreadcrumbItem(
                        label: 'Znaki i Praktyka',
                        onTap: () {},
                      ),
                      DaylightBreadcrumbItem(
                        label: 'Znaki zakazu',
                        onTap: () {},
                      ),
                      const DaylightBreadcrumbItem(label: 'B-20 STOP'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('daylight_header_back_btn')), findsOneWidget);
        expect(find.text('B-20 STOP'), findsOneWidget);
        expect(
          find.text('Znak zakazu zatrzymywania przed skrzyżowaniem'),
          findsOneWidget,
        );
        expect(find.text('PoRD 2026'), findsOneWidget);

        // Na mobile (< 768 px) okruszki są ukryte
        expect(find.text('Znaki i Praktyka'), findsNothing);
        expect(find.text('Znaki zakazu'), findsNothing);

        // Sprawdzenie tła colors.card oraz dolnej linii 1px solid colors.border
        final DecoratedBox headerBox = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byKey(const Key('page_header')),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final BoxDecoration headerDecoration =
            headerBox.decoration as BoxDecoration;
        expect(headerDecoration.color, AppColors.lightCard);
        expect(
          headerDecoration.border,
          const Border(
            bottom: BorderSide(color: AppColors.lightBorder, width: 1),
          ),
        );

        await tester.tap(find.byKey(const Key('daylight_header_back_btn')));
        await tester.pumpAndSettle();
        expect(backCount, 1);
      },
    );

    testWidgets(
      'wyświetla klikalne okruszki na desktopie (>= 768 px / >= 1024 px) i obsługuje hover',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        int rootCrumbTaps = 0;
        int categoryCrumbTaps = 0;
        int actionTaps = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            themeMode: ThemeMode.light,
            home: Scaffold(
              appBar: DaylightPageHeader(
                key: const Key('desktop_header'),
                title: 'B-20 STOP',
                subtitle: 'Obowiązek zatrzymania pojazdu',
                statusLabel: '3 pkt WORD',
                statusColor: AppColors.error,
                breadcrumbs: <DaylightBreadcrumbItem>[
                  DaylightBreadcrumbItem(
                    itemKey: const Key('crumb_root'),
                    label: 'Znaki i Praktyka',
                    icon: Icons.signpost_rounded,
                    onTap: () => rootCrumbTaps++,
                  ),
                  DaylightBreadcrumbItem(
                    itemKey: const Key('crumb_category'),
                    label: 'Znaki zakazu',
                    onTap: () => categoryCrumbTaps++,
                  ),
                  const DaylightBreadcrumbItem(
                    itemKey: Key('crumb_current'),
                    label: 'B-20 STOP',
                  ),
                ],
                actions: <Widget>[
                  IconButton(
                    key: const Key('header_share_btn'),
                    onPressed: () => actionTaps++,
                    icon: const Icon(Icons.share_rounded),
                  ),
                ],
              ),
              body: const SizedBox.shrink(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Znaki i Praktyka'), findsOneWidget);
        expect(find.text('Znaki zakazu'), findsOneWidget);
        expect(find.text('B-20 STOP'), findsNWidgets(2));
        expect(find.text('3 pkt WORD'), findsOneWidget);

        // Kliknięcia okruszków i akcji
        await tester.tap(find.byKey(const Key('crumb_root')));
        await tester.tap(find.byKey(const Key('crumb_category')));
        await tester.tap(find.byKey(const Key('header_share_btn')));
        await tester.pumpAndSettle();

        expect(rootCrumbTaps, 1);
        expect(categoryCrumbTaps, 1);
        expect(actionTaps, 1);

        // Stan hover myszką na przycisku powrotu
        final TestGesture mouseGesture = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
        );
        await mouseGesture.addPointer(location: Offset.zero);
        addTearDown(mouseGesture.removePointer);

        await mouseGesture.moveTo(
          tester.getCenter(find.byKey(const Key('daylight_header_back_btn'))),
        );
        await tester.pumpAndSettle();

        final AnimatedContainer backContainer =
            tester.widget<AnimatedContainer>(
          find
              .descendant(
                of: find.byKey(const Key('daylight_header_back_btn')),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        final BoxDecoration backHoverDecoration =
            backContainer.decoration! as BoxDecoration;
        expect(backHoverDecoration.color, AppColors.lightSurfaceHover);

        // Stan hover myszką na klikalnym okruszku
        await mouseGesture.moveTo(
          tester.getCenter(find.byKey(const Key('crumb_root'))),
        );
        await tester.pumpAndSettle();

        final AnimatedContainer crumbContainer =
            tester.widget<AnimatedContainer>(
          find
              .descendant(
                of: find.byKey(const Key('crumb_root')),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        final BoxDecoration crumbHoverDecoration =
            crumbContainer.decoration! as BoxDecoration;
        expect(crumbHoverDecoration.color, AppColors.lightSurfaceHover);
      },
    );

    testWidgets(
      'renderuje poprawnie Ciemny Motyw OLED i automatycznie cofa stos GoRouter',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final GoRouter router = GoRouter(
          initialLocation: '/home',
          routes: <RouteBase>[
            GoRoute(
              path: '/home',
              builder: (BuildContext context, GoRouterState state) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => context.push('/simulator'),
                    child: const Text('Otwórz symulator'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/simulator',
              builder: (BuildContext context, GoRouterState state) => Scaffold(
                appBar: DaylightPageHeader(
                  key: const Key('dark_header'),
                  title: 'Symulator Placu',
                  breadcrumbs: <DaylightBreadcrumbItem>[
                    DaylightBreadcrumbItem(
                      label: 'Plac WORD',
                      onTap: () => context.pop(),
                    ),
                    const DaylightBreadcrumbItem(label: 'Symulator Placu'),
                  ],
                ),
                body: const Center(child: Text('Widok symulatora')),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(1024, 768),
              disableAnimations: true,
            ),
            child: MaterialApp.router(
              theme: AppTheme.darkTheme,
              themeMode: ThemeMode.dark,
              routerConfig: router,
            ),
          ),
        );

        await tester.tap(find.text('Otwórz symulator'));
        await tester.pumpAndSettle();
        expect(find.text('Widok symulatora'), findsOneWidget);

        final DecoratedBox headerBox = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byKey(const Key('dark_header')),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final BoxDecoration decoration = headerBox.decoration as BoxDecoration;
        expect(decoration.color, AppColors.darkCard);
        expect(
          decoration.border,
          const Border(
            bottom: BorderSide(color: AppColors.darkBorder, width: 1),
          ),
        );

        await tester.tap(find.byKey(const Key('daylight_header_back_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Otwórz symulator'), findsOneWidget);
        expect(find.text('Widok symulatora'), findsNothing);
      },
    );
  });

  group('AppHeader z okruszkami', () {
    testWidgets(
      'pokazuje okruszki >= 768 px, ukrywa < 768 px i zachowuje wygląd Daylight',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        int crumbTapped = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              appBar: AppHeader(
                key: const Key('enriched_app_header'),
                title: 'Kalkulator Punktów Karnych',
                breadcrumbs: <DaylightBreadcrumbItem>[
                  DaylightBreadcrumbItem(
                    itemKey: const Key('app_header_crumb'),
                    label: 'Kompendium',
                    onTap: () => crumbTapped++,
                  ),
                  const DaylightBreadcrumbItem(label: 'Taryfikator 2026'),
                ],
              ),
              body: const SizedBox.shrink(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kompendium'), findsOneWidget);
        expect(find.text('Taryfikator 2026'), findsOneWidget);
        expect(find.text('Kalkulator Punktów Karnych'), findsOneWidget);

        await tester.tap(find.byKey(const Key('app_header_crumb')));
        await tester.pumpAndSettle();
        expect(crumbTapped, 1);

        // Na wąskim ekranie okruszki znikają, tytuł pozostaje bez przepełnienia
        tester.view.physicalSize = const Size(375, 812);
        await tester.pumpAndSettle();
        expect(find.text('Kompendium'), findsNothing);
        expect(find.text('Kalkulator Punktów Karnych'), findsOneWidget);
      },
    );
  });
}
