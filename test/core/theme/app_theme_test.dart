import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_theme.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/dashboard/dashboard_screen.dart';
import 'package:nauka_jazdy/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppColors & AppColorExtension', () {
    test('matches exact light, dark OLED and semantic accent palette', () {
      // Light
      expect(AppColors.lightBackground, const Color(0xFFF8FAFC));
      expect(AppColors.lightCard, const Color(0xFFFFFFFF));
      expect(AppColors.lightBorder, const Color(0xFFE2E8F0));
      expect(AppColors.lightTextPrimary, const Color(0xFF0F172A));
      expect(AppColors.lightTextSecondary, const Color(0xFF64748B));

      // Dark (OLED friendly)
      expect(AppColors.darkBackground, const Color(0xFF0B0F19));
      expect(AppColors.darkCard, const Color(0xFF111827));
      expect(AppColors.darkBorder, const Color(0xFF1E293B));
      expect(AppColors.darkTextPrimary, const Color(0xFFF8FAFC));
      expect(AppColors.darkTextSecondary, const Color(0xFF94A3B8));

      // Accents
      expect(AppColors.primary, const Color(0xFF2563EB));
      expect(AppColors.secondary, const Color(0xFF0EA5E9));
      expect(AppColors.success, const Color(0xFF10B981));
      expect(AppColors.error, const Color(0xFFEF4444));
      expect(AppColors.warning, const Color(0xFFF59E0B));
      expect(AppColors.proPurple, const Color(0xFF8B5CF6));
      expect(AppColors.proGold, const Color(0xFFF59E0B));
      expect(
        AppColors.proGradient.colors,
        const [Color(0xFF8B5CF6), Color(0xFFF59E0B)],
      );
    });

    test('AppColorExtension copyWith and lerp interpolate correctly', () {
      final copied = AppColorExtension.light.copyWith(
        primary: Colors.indigo,
        primaryText: Colors.indigoAccent,
      );
      expect(copied.primary, Colors.indigo);
      expect(copied.primaryText, Colors.indigoAccent);
      expect(copied.background, AppColors.lightBackground);
      expect(copied.textCaption, AppColorExtension.light.textCaption);

      final lerped = AppColorExtension.light.lerp(AppColorExtension.dark, 0.5);
      expect(
        lerped.background,
        Color.lerp(AppColors.lightBackground, AppColors.darkBackground, 0.5),
      );
      expect(
        lerped.card,
        Color.lerp(AppColors.lightCard, AppColors.darkCard, 0.5),
      );
      expect(
        lerped.primaryText,
        Color.lerp(
          AppColorExtension.light.primaryText,
          AppColorExtension.dark.primaryText,
          0.5,
        ),
      );
      expect(
        lerped.textCaption,
        Color.lerp(
          AppColorExtension.light.textCaption,
          AppColorExtension.dark.textCaption,
          0.5,
        ),
      );
    });

    test('WCAG AA contrast ratio (>= 4.5) holds for all 5 text tokens on light and dark cards', () {
      double contrastRatio(Color fg, Color bg) {
        final l1 = fg.computeLuminance();
        final l2 = bg.computeLuminance();
        final lighter = math.max(l1, l2);
        final darker = math.min(l1, l2);
        return (lighter + 0.05) / (darker + 0.05);
      }

      final lightTokens = <String, Color>{
        'light.primaryText': AppColorExtension.light.primaryText,
        'light.successText': AppColorExtension.light.successText,
        'light.warningText': AppColorExtension.light.warningText,
        'light.secondaryText': AppColorExtension.light.secondaryText,
        'light.textCaption': AppColorExtension.light.textCaption,
      };
      for (final entry in lightTokens.entries) {
        final ratio = contrastRatio(entry.value, AppColorExtension.light.card);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '${entry.key} on light.card must be >= 4.5:1 (got ${ratio.toStringAsFixed(2)})',
        );
      }

      final darkTokens = <String, Color>{
        'dark.primaryText': AppColorExtension.dark.primaryText,
        'dark.successText': AppColorExtension.dark.successText,
        'dark.warningText': AppColorExtension.dark.warningText,
        'dark.secondaryText': AppColorExtension.dark.secondaryText,
        'dark.textCaption': AppColorExtension.dark.textCaption,
      };
      for (final entry in darkTokens.entries) {
        final ratio = contrastRatio(entry.value, AppColorExtension.dark.card);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '${entry.key} on dark.card must be >= 4.5:1 (got ${ratio.toStringAsFixed(2)})',
        );
      }
    });
  });

  group('AppTypography', () {
    test('uses Inter across scale without negative letterSpacing', () {
      final styles = <TextStyle?>[
        AppTypography.displayLarge,
        AppTypography.displayMedium,
        AppTypography.displaySmall,
        AppTypography.headlineLarge,
        AppTypography.headlineMedium,
        AppTypography.headlineSmall,
        AppTypography.titleLarge,
        AppTypography.titleMedium,
        AppTypography.titleSmall,
        AppTypography.bodyLarge,
        AppTypography.bodyMedium,
        AppTypography.bodySmall,
        AppTypography.labelLarge,
        AppTypography.labelMedium,
        AppTypography.labelSmall,
        AppTypography.lightTextTheme.displayLarge,
        AppTypography.lightTextTheme.headlineMedium,
        AppTypography.lightTextTheme.titleLarge,
        AppTypography.lightTextTheme.bodyLarge,
        AppTypography.lightTextTheme.labelMedium,
        AppTypography.darkTextTheme.displayLarge,
        AppTypography.darkTextTheme.headlineMedium,
        AppTypography.darkTextTheme.titleLarge,
        AppTypography.darkTextTheme.bodyLarge,
        AppTypography.darkTextTheme.labelMedium,
      ];

      for (final style in styles) {
        expect(style, isNotNull);
        expect(style!.fontFamily, 'Inter');
        expect(style.letterSpacing, isNotNull);
        expect(style.letterSpacing!, greaterThanOrEqualTo(0.0));
      }

      expect(
        AppTypography.lightTextTheme.displayLarge!.color,
        AppColors.lightTextPrimary,
      );
      expect(
        AppTypography.lightTextTheme.labelMedium!.color,
        AppColors.lightTextSecondary,
      );
      expect(
        AppTypography.darkTextTheme.bodyLarge!.color,
        AppColors.darkTextPrimary,
      );
      expect(
        AppTypography.darkTextTheme.labelMedium!.color,
        AppColors.darkTextSecondary,
      );
    });
  });

  group('AppTheme', () {
    test('lightTheme and darkTheme configure M3, cards, borders and extensions',
        () {
      final light = AppTheme.lightTheme;
      expect(light.useMaterial3, isTrue);
      expect(light.brightness, Brightness.light);
      expect(light.scaffoldBackgroundColor, AppColors.lightBackground);
      expect(light.cardTheme.color, AppColors.lightCard);
      final lightCardShape = light.cardTheme.shape! as RoundedRectangleBorder;
      expect(lightCardShape.side.color, AppColors.lightBorder);
      expect(lightCardShape.side.width, 1);
      expect(light.colorScheme.primary, AppColors.primary);
      expect(light.colorScheme.secondary, AppColors.secondary);
      expect(light.colorScheme.error, AppColors.error);
      expect(light.extension<AppColorExtension>(), AppColorExtension.light);

      final dark = AppTheme.darkTheme;
      expect(dark.useMaterial3, isTrue);
      expect(dark.brightness, Brightness.dark);
      expect(dark.scaffoldBackgroundColor, AppColors.darkBackground);
      expect(dark.cardTheme.color, AppColors.darkCard);
      final darkCardShape = dark.cardTheme.shape! as RoundedRectangleBorder;
      expect(darkCardShape.side.color, AppColors.darkBorder);
      expect(darkCardShape.side.width, 1);
      expect(dark.colorScheme.primary, AppColors.primary);
      expect(dark.colorScheme.onSurface, AppColors.darkTextPrimary);
      expect(dark.extension<AppColorExtension>(), AppColorExtension.dark);
    });

    test(
        'lightTheme and darkTheme define micro-interactions, focusColor, radii, searchBarTheme, badgeTheme and component themes',
        () {
      final light = AppTheme.lightTheme;
      final dark = AppTheme.darkTheme;

      // Focus, hover, splashFactory
      expect(light.focusColor, AppColors.primary.withValues(alpha: 0.14));
      expect(dark.focusColor, AppColors.primary.withValues(alpha: 0.14));
      expect(light.hoverColor, AppColors.lightSurfaceHover);
      expect(dark.hoverColor, Colors.white.withValues(alpha: 0.04));
      expect(light.splashFactory, InkSparkle.splashFactory);
      expect(dark.splashFactory, InkSparkle.splashFactory);

      // Radii rhythm: 18px cards, 14px buttons/searchBar, 12px chips
      final lightCardShape = light.cardTheme.shape! as RoundedRectangleBorder;
      expect(lightCardShape.borderRadius, BorderRadius.circular(18));
      final filledShape =
          light.filledButtonTheme.style!.shape!.resolve({})! as RoundedRectangleBorder;
      expect(filledShape.borderRadius, BorderRadius.circular(14));
      final outlinedShape =
          light.outlinedButtonTheme.style!.shape!.resolve({})! as RoundedRectangleBorder;
      expect(outlinedShape.borderRadius, BorderRadius.circular(14));
      final chipShape = light.chipTheme.shape! as RoundedRectangleBorder;
      expect(chipShape.borderRadius, BorderRadius.circular(12));
      final segmentedShape =
          light.segmentedButtonTheme.style!.shape!.resolve({})! as RoundedRectangleBorder;
      expect(segmentedShape.borderRadius, BorderRadius.circular(12));

      // FocusVisible borders for keyboard navigation
      final focusedOutlineSide =
          light.outlinedButtonTheme.style!.side!.resolve({WidgetState.focused})!;
      expect(focusedOutlineSide.color, AppColors.primary);
      expect(focusedOutlineSide.width, 1.5);
      final focusedChipSide =
          (light.chipTheme.side! as WidgetStateBorderSide)
              .resolve({WidgetState.focused})!;
      expect(focusedChipSide.color, AppColors.primary);
      expect(focusedChipSide.width, 1.5);

      // searchBarTheme & badgeTheme
      expect(
        light.searchBarTheme.backgroundColor!.resolve({}),
        AppColors.lightCard,
      );
      expect(
        dark.searchBarTheme.backgroundColor!.resolve({}),
        AppColors.darkCard,
      );
      final searchBarShape =
          light.searchBarTheme.shape!.resolve({})! as RoundedRectangleBorder;
      expect(searchBarShape.borderRadius, BorderRadius.circular(14));
      expect(
        light.searchBarTheme.side!.resolve({WidgetState.focused})!.color,
        AppColors.primary,
      );
      expect(light.badgeTheme.backgroundColor, AppColors.primary);
      expect(light.badgeTheme.textColor, Colors.white);
      expect(dark.badgeTheme.backgroundColor, AppColors.primary);

      // tabBarTheme, tooltipTheme, popupMenuTheme, expansionTileTheme, lightCardShadows
      expect(light.tabBarTheme.labelColor, AppColorExtension.light.primaryText);
      expect(
        light.tabBarTheme.unselectedLabelColor,
        AppColorExtension.light.textCaption,
      );
      expect(light.tabBarTheme.indicatorColor, AppColors.primary);
      expect(light.tabBarTheme.dividerColor, AppColors.lightBorder);

      final tooltipDecoration =
          light.tooltipTheme.decoration! as BoxDecoration;
      expect(tooltipDecoration.color, AppColors.lightTextPrimary);
      expect(tooltipDecoration.borderRadius, BorderRadius.circular(10));
      expect(light.tooltipTheme.textStyle?.color, Colors.white);

      expect(light.popupMenuTheme.color, AppColors.lightCard);
      final popupShape =
          light.popupMenuTheme.shape! as RoundedRectangleBorder;
      expect(popupShape.borderRadius, BorderRadius.circular(16));
      expect(popupShape.side.color, AppColors.lightBorder);

      expect(light.expansionTileTheme.backgroundColor, AppColors.lightCard);
      expect(
        light.expansionTileTheme.collapsedBackgroundColor,
        AppColors.lightCard,
      );
      expect(light.expansionTileTheme.iconColor, AppColors.primary);
      final expansionShape =
          light.expansionTileTheme.shape! as RoundedRectangleBorder;
      expect(expansionShape.borderRadius, BorderRadius.circular(18));

      expect(AppColors.lightCardShadows, hasLength(2));
      expect(AppColors.lightCardShadows.first.blurRadius, 3);
      expect(AppColors.lightCardShadows.last.blurRadius, 18);
    });

    testWidgets('MyApp wires AppTheme and switches cleanly to OLED Dark Mode',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarding_completed': true,
        'app_theme_mode': 'light',
      });
      late SharedPreferences prefs;
      await tester.runAsync(() async {
        prefs = await SharedPreferences.getInstance();
        await QuestionRepository.instance.ensureInitialized();
        await ProgressRepository.instance.ensureInitialized();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.theme, AppTheme.lightTheme);
      expect(materialApp.darkTheme, AppTheme.darkTheme);

      final mainPageContext = tester.element(find.byType(DashboardScreen));
      expect(Theme.of(mainPageContext).brightness, Brightness.light);
      expect(mainPageContext.appColors.background, AppColors.lightBackground);

      final container = ProviderScope.containerOf(mainPageContext);
      await container
          .read(appSettingsProvider.notifier)
          .setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();

      final darkContext = tester.element(find.byType(DashboardScreen));
      expect(Theme.of(darkContext).brightness, Brightness.dark);
      expect(
        Theme.of(darkContext).scaffoldBackgroundColor,
        AppColors.darkBackground,
      );
      expect(darkContext.appColors.card, AppColors.darkCard);
      expect(darkContext.appColors.border, AppColors.darkBorder);

      final overlayRegion = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
      );
      expect(overlayRegion.value.statusBarIconBrightness, Brightness.light);
    });
  });
}

