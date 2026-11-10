import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppCard', () {
    late List<MethodCall> platformCalls;

    setUp(() {
      platformCalls = <MethodCall>[];
      HapticService.syncEnabled(true);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        platformCalls.add(call);
        return null;
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    testWidgets(
        'renders 20px radius, 1px border, subtle shadow and 0.98 press scale',
        (tester) async {
      var tapCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Center(
              child: AppCard(
                onTap: () => tapCount++,
                child: const Text('Karta nauki'),
              ),
            ),
          ),
        ),
      );

      final container = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(AppCard),
              matching: find.byType(Container),
            )
            .first,
      );

      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.color, AppColors.lightCard);
      expect(decoration.borderRadius, BorderRadius.circular(20));
      expect(decoration.boxShadow, hasLength(1));
      final shadow = decoration.boxShadow!.single;
      expect(shadow.blurRadius, 16);
      expect(shadow.offset, const Offset(0, 4));
      expect(shadow.color.a, closeTo(0.04, 0.005));

      final foreground = container.foregroundDecoration! as BoxDecoration;
      expect(foreground.borderRadius, BorderRadius.circular(20));
      expect(
        foreground.border,
        Border.all(color: AppColors.lightBorder, width: 1),
      );

      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        1.0,
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Karta nauki')),
      );
      await tester.pump(const Duration(milliseconds: 120));

      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        0.98,
      );

      await gesture.up();
      await tester.pumpAndSettle();

      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        1.0,
      );
      expect(tapCount, 1);
      expect(
        platformCalls.any(
          (c) =>
              c.method == 'HapticFeedback.vibrate' &&
              c.arguments == 'HapticFeedbackType.lightImpact',
        ),
        isTrue,
      );
    });

    testWidgets('stays at scale 1.0 when non-interactive and honors dark theme',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Center(
              child: AppCard(
                child: Text('Statyczna karta'),
              ),
            ),
          ),
        ),
      );

      final container = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(AppCard),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = container.decoration! as BoxDecoration;
      final foreground = container.foregroundDecoration! as BoxDecoration;
      expect(decoration.color, AppColors.darkCard);
      expect(
        foreground.border,
        Border.all(color: AppColors.darkBorder, width: 1),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Statyczna karta')),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        1.0,
      );
      await gesture.up();
      await tester.pump();
    });
  });
}

