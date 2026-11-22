import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_slide_visual_diagram.dart';

void main() {
  group('OskSlideVisualDiagram & OskSlideVisualDiagramPainter', () {
    test('udostępnia dokładnie 14 zdefiniowanych diagramów PoRD 2026', () {
      expect(kSupportedVisualDiagramIds.length, 14);
      expect(kOskVisualDiagrams.length, 14);
      for (final String id in kSupportedVisualDiagramIds) {
        expect(OskSlideVisualDiagram.isSupported(id), isTrue);
        final spec = kOskVisualDiagrams[id]!;
        expect(spec.titlePl.trim(), isNotEmpty);
        expect(spec.subtitlePl.trim(), isNotEmpty);
        expect(spec.semanticsLabel.trim(), isNotEmpty);
      }
      expect(OskSlideVisualDiagram.isSupported('unknown_id'), isFalse);
    });

    for (final String diagramId in kSupportedVisualDiagramIds) {
      testWidgets(
        'renderuje diagram "$diagramId" bez błędów w Light i Dark Mode',
        (WidgetTester tester) async {
          for (final ThemeData theme in <ThemeData>[
            AppTheme.lightTheme,
            AppTheme.darkTheme,
          ]) {
            await tester.pumpWidget(
              MaterialApp(
                theme: theme,
                home: Scaffold(
                  body: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: 640,
                      child: OskSlideVisualDiagram(diagramId: diagramId),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            expect(
              find.byKey(Key('osk-visual-diagram-$diagramId')),
              findsOneWidget,
            );
            expect(
              find.text(kOskVisualDiagrams[diagramId]!.titlePl),
              findsOneWidget,
            );
            expect(
              find.byWidgetPredicate(
                (Widget w) =>
                    w is CustomPaint &&
                    w.painter is OskSlideVisualDiagramPainter,
              ),
              findsOneWidget,
            );
          }
        },
      );
    }

    testWidgets(
      'renderuje bezpieczny fallback dla nieznanego diagramId',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: OskSlideVisualDiagram(diagramId: 'non_existent_diagram'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('osk-visual-diagram-non_existent_diagram')),
          findsNothing,
        );
      },
    );

    test('shouldRepaint reaguje na zmianę diagramId lub motywu', () {
      const p1 = OskSlideVisualDiagramPainter(
        diagramId: 'road_hierarchy_pyramid',
        isDark: false,
        colors: AppColorExtension.light,
      );
      const p2 = OskSlideVisualDiagramPainter(
        diagramId: 'road_hierarchy_pyramid',
        isDark: false,
        colors: AppColorExtension.light,
      );
      const p3 = OskSlideVisualDiagramPainter(
        diagramId: 'emergency_corridor',
        isDark: true,
        colors: AppColorExtension.dark,
      );

      expect(p1.shouldRepaint(p2), isFalse);
      expect(p1.shouldRepaint(p3), isTrue);
    });
  });
}
