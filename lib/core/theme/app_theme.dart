import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';

/// Główna konfiguracja motywów aplikacji (`lightTheme` i `darkTheme`) zgodna
/// ze standardem Material 3 oraz stylistyką App Store.
abstract final class AppTheme {
  static const double _cardRadius = 18.0;
  static const double _controlRadius = 14.0;
  static const double _chipRadius = 12.0;
  static const double _dialogRadius = 22.0;

  static const ColorScheme _lightColorScheme = ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    primaryContainer: AppColors.primaryContainerLight,
    onPrimaryContainer: AppColors.primaryHover,
    secondary: AppColors.secondary,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.secondaryContainerLight,
    onSecondaryContainer: AppColors.secondaryDark,
    tertiary: AppColors.proPurple,
    onTertiary: Colors.white,
    tertiaryContainer: AppColors.proContainerLight,
    onTertiaryContainer: AppColors.onProContainerLight,
    error: AppColors.error,
    onError: Colors.white,
    errorContainer: AppColors.errorContainerLight,
    onErrorContainer: AppColors.onErrorContainerLight,
    surface: AppColors.lightCard,
    onSurface: AppColors.lightTextPrimary,
    onSurfaceVariant: AppColors.lightTextSecondary,
    surfaceContainerLowest: AppColors.lightCard,
    surfaceContainerLow: AppColors.lightBackground,
    surfaceContainer: AppColors.lightSurfaceElevated,
    surfaceContainerHigh: AppColors.lightBorder,
    surfaceContainerHighest: AppColors.lightBorderStrong,
    outline: AppColors.lightBorderStrong,
    outlineVariant: AppColors.lightBorder,
  );

  static const ColorScheme _darkColorScheme = ColorScheme.dark(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    primaryContainer: AppColors.primaryContainerDark,
    onPrimaryContainer: AppColors.onPrimaryContainerDark,
    secondary: AppColors.secondary,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.secondaryContainerDark,
    onSecondaryContainer: AppColors.onSecondaryContainerDark,
    tertiary: AppColors.proPurple,
    onTertiary: Colors.white,
    tertiaryContainer: AppColors.proContainerDark,
    onTertiaryContainer: AppColors.onProContainerDark,
    error: AppColors.error,
    onError: Colors.white,
    errorContainer: AppColors.errorContainerDark,
    onErrorContainer: AppColors.onErrorContainerDark,
    surface: AppColors.darkCard,
    onSurface: AppColors.darkTextPrimary,
    onSurfaceVariant: AppColors.darkTextSecondary,
    surfaceContainerLowest: AppColors.darkBackground,
    surfaceContainerLow: AppColors.darkCard,
    surfaceContainer: AppColors.darkSurfaceElevated,
    surfaceContainerHigh: AppColors.darkBorder,
    surfaceContainerHighest: AppColors.darkBorderStrong,
    outline: AppColors.darkBorderStrong,
    outlineVariant: AppColors.darkBorder,
  );

  static final Map<TargetPlatform, ThemeData> _lightCache = {};
  static final Map<TargetPlatform, ThemeData> _darkCache = {};

  /// Jasny motyw aplikacji z tłem `#F8FAFC`, białymi kartami i obramowaniem `1px`.
  static ThemeData get lightTheme => _lightCache.putIfAbsent(
        defaultTargetPlatform,
        () => _buildTheme(
          brightness: Brightness.light,
          platform: defaultTargetPlatform,
          colorScheme: _lightColorScheme,
          tokens: AppColorExtension.light,
          textTheme: AppTypography.lightTextTheme,
        ),
      );

  /// Ciemny motyw OLED-friendly z tłem `#0B0F19` i kartami `#111827`.
  static ThemeData get darkTheme => _darkCache.putIfAbsent(
        defaultTargetPlatform,
        () => _buildTheme(
          brightness: Brightness.dark,
          platform: defaultTargetPlatform,
          colorScheme: _darkColorScheme,
          tokens: AppColorExtension.dark,
          textTheme: AppTypography.darkTextTheme,
        ),
      );

  /// Styl nakładki systemowej (pasek stanu i nawigacji) dopasowany do jasności.
  static SystemUiOverlayStyle systemOverlayStyleFor(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
      statusBarColor: Colors.transparent,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required TargetPlatform platform,
    required ColorScheme colorScheme,
    required AppColorExtension tokens,
    required TextTheme textTheme,
  }) {
    final isDark = brightness == Brightness.dark;
    final focusColor = AppColors.primary.withValues(alpha: 0.14);
    final hoverColor = isDark
        ? Colors.white.withValues(alpha: 0.04)
        : AppColors.lightSurfaceHover;
    final borderStrong =
        isDark ? AppColors.darkBorderStrong : AppColors.lightBorderStrong;
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(_controlRadius),
    );
    final buttonTextStyle = AppTypography.labelLarge.copyWith(fontSize: 15);
    final inputBorderSide = BorderSide(color: tokens.border, width: 1);
    final focusRingSide = WidgetStateBorderSide.resolveWith((states) {
      if (states.contains(WidgetState.focused)) {
        return const BorderSide(color: AppColors.primary, width: 1.5);
      }
      return BorderSide.none;
    });
    final controlOverlayColor = WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.focused)) {
        return focusColor;
      }
      if (states.contains(WidgetState.hovered)) {
        return hoverColor;
      }
      return null;
    });
    final primaryButtonOverlay = WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.focused)) {
        return Colors.white.withValues(alpha: 0.16);
      }
      if (states.contains(WidgetState.hovered)) {
        return Colors.white.withValues(alpha: 0.08);
      }
      return null;
    });
    final primaryButtonFocusSide = WidgetStateBorderSide.resolveWith((states) {
      if (states.contains(WidgetState.focused)) {
        return BorderSide(
          color: isDark ? Colors.white : AppColors.primaryHover,
          width: 2,
        );
      }
      return BorderSide.none;
    });

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      platform: platform,
      fontFamily: AppTypography.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.background,
      canvasColor: tokens.background,
      cardColor: tokens.card,
      dividerColor: tokens.border,
      focusColor: focusColor,
      hoverColor: hoverColor,
      highlightColor: AppColors.primary.withValues(alpha: isDark ? 0.10 : 0.06),
      splashColor: AppColors.primary.withValues(alpha: isDark ? 0.12 : 0.08),
      splashFactory: InkSparkle.splashFactory,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.background,
        foregroundColor: tokens.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        systemOverlayStyle: systemOverlayStyleFor(brightness),
      ),
      cardTheme: CardThemeData(
        color: tokens.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_cardRadius),
          side: BorderSide(color: tokens.border, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? AppColors.primary : tokens.textSecondary,
            size: 22,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return AppTypography.labelMedium.copyWith(
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? AppColors.primary : tokens.textSecondary,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: buttonShape,
          textStyle: buttonTextStyle,
        ).copyWith(
          overlayColor: primaryButtonOverlay,
          side: primaryButtonFocusSide,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: buttonShape,
          textStyle: buttonTextStyle,
        ).copyWith(
          overlayColor: primaryButtonOverlay,
          side: primaryButtonFocusSide,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.textPrimary,
          backgroundColor: tokens.card,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: buttonShape,
          textStyle: buttonTextStyle,
        ).copyWith(
          overlayColor: controlOverlayColor,
          side: WidgetStateBorderSide.resolveWith((states) {
            if (states.contains(WidgetState.focused)) {
              return const BorderSide(color: AppColors.primary, width: 1.5);
            }
            if (states.contains(WidgetState.hovered)) {
              return BorderSide(color: borderStrong, width: 1);
            }
            return BorderSide(color: tokens.border, width: 1);
          }),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: buttonShape,
          textStyle: buttonTextStyle,
        ).copyWith(
          overlayColor: controlOverlayColor,
          side: focusRingSide,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.card,
        hoverColor: hoverColor,
        focusColor: focusColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
        labelStyle: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_controlRadius),
          borderSide: inputBorderSide,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_controlRadius),
          borderSide: inputBorderSide,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_controlRadius),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_controlRadius),
          borderSide: const BorderSide(color: AppColors.error, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_controlRadius),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
      searchBarTheme: SearchBarThemeData(
        backgroundColor: WidgetStatePropertyAll(tokens.card),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(0),
        overlayColor: controlOverlayColor,
        side: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.focused)) {
            return const BorderSide(color: AppColors.primary, width: 1.5);
          }
          if (states.contains(WidgetState.hovered)) {
            return BorderSide(color: borderStrong, width: 1);
          }
          return inputBorderSide;
        }),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_controlRadius),
          ),
        ),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 16),
        ),
        constraints: const BoxConstraints(minHeight: 48),
        textStyle: WidgetStatePropertyAll(
          textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
        ),
        hintStyle: WidgetStatePropertyAll(
          textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
        ),
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: AppColors.primary,
        textColor: Colors.white,
        smallSize: 8,
        largeSize: 18,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        textStyle: AppTypography.labelSmall.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tokens.card,
        selectedColor: AppColors.primary.withValues(alpha: isDark ? 0.24 : 0.12),
        checkmarkColor: AppColors.primary,
        labelStyle: AppTypography.labelLarge.copyWith(color: tokens.textPrimary),
        secondaryLabelStyle:
            AppTypography.labelLarge.copyWith(color: AppColors.primary),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_chipRadius),
        ),
        side: WidgetStateBorderSide.resolveWith((states) {
          if (states.contains(WidgetState.focused)) {
            return const BorderSide(color: AppColors.primary, width: 1.5);
          }
          final isSelected = states.contains(WidgetState.selected);
          return BorderSide(
            color: isSelected ? AppColors.primary : tokens.border,
            width: 1,
          );
        }),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.primary.withValues(alpha: isDark ? 0.24 : 0.12);
            }
            return tokens.card;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return isDark ? tokens.textPrimary : AppColors.primary;
            }
            return tokens.textSecondary;
          }),
          overlayColor: controlOverlayColor,
          side: WidgetStateBorderSide.resolveWith((states) {
            if (states.contains(WidgetState.focused)) {
              return const BorderSide(color: AppColors.primary, width: 1.5);
            }
            if (states.contains(WidgetState.selected)) {
              return const BorderSide(color: AppColors.primary, width: 1);
            }
            return BorderSide(color: tokens.border, width: 1);
          }),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(_chipRadius),
            ),
          ),
          textStyle: WidgetStateProperty.all(AppTypography.labelLarge),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: tokens.textSecondary,
        titleTextStyle: textTheme.titleMedium,
        subtitleTextStyle: textTheme.bodySmall,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_controlRadius),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return tokens.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return tokens.surfaceElevated;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return tokens.border;
        }),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.border,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_dialogRadius),
          side: BorderSide(color: tokens.border, width: 1),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            isDark ? AppColors.darkSurfaceElevated : AppColors.lightTextPrimary,
        contentTextStyle: AppTypography.bodyMedium.copyWith(
          color: AppColors.darkTextPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_controlRadius),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: tokens.border,
        circularTrackColor: tokens.border,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.primary,
        unselectedLabelColor: tokens.textSecondary,
        labelStyle: AppTypography.labelLarge.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: AppTypography.labelLarge.copyWith(
          fontWeight: FontWeight.w500,
        ),
        indicatorColor: AppColors.primary,
        dividerColor: tokens.border,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurfaceElevated : AppColors.lightTextPrimary,
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: AppTypography.labelSmall.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: tokens.card,
        surfaceTintColor: Colors.transparent,
        elevation: isDark ? 4 : 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: tokens.border, width: 1),
        ),
        textStyle: textTheme.bodyMedium,
      ),
      expansionTileTheme: ExpansionTileThemeData(
        backgroundColor: tokens.card,
        collapsedBackgroundColor: tokens.card,
        textColor: tokens.textPrimary,
        collapsedTextColor: tokens.textPrimary,
        iconColor: AppColors.primary,
        collapsedIconColor: tokens.textSecondary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_cardRadius),
          side: BorderSide(color: tokens.border, width: 1),
        ),
        collapsedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_cardRadius),
          side: BorderSide(color: tokens.border, width: 1),
        ),
      ),
    );
  }
}

