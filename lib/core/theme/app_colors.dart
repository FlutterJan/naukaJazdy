import 'package:flutter/material.dart';

/// Paleta kolorów korporacyjnego Design Systemu aplikacji `nauka_jazdy`.
///
/// Zaprojektowana pod maksymalną czytelność w trybie jasnym (Slate Light)
/// oraz energooszczędnym trybie ciemnym przyjaznym ekranom OLED.
abstract final class AppColors {
  // ---------------------------------------------------------------------------
  // Kolory akcentowe i semantyczne (wspólne dla obu motywów)
  // ---------------------------------------------------------------------------

  /// Główny kolor marki — Royal / Electric Blue.
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryHover = Color(0xFF1D4ED8);
  static const Color primaryContainerLight = Color(0xFFDBEAFE);
  static const Color primaryContainerDark = Color(0xFF172554);
  static const Color onPrimaryContainerDark = Color(0xFFBFDBFE);

  /// Drugorzędny kolor akcentowy — Sky Blue.
  static const Color secondary = Color(0xFF0EA5E9);
  static const Color secondaryDark = Color(0xFF0369A1);
  static const Color secondaryContainerLight = Color(0xFFE0F2FE);
  static const Color secondaryContainerDark = Color(0xFF0C4A6E);
  static const Color onSecondaryContainerDark = Color(0xFFBAE6FD);

  /// Sukces / poprawna odpowiedź — Szmaragdowa zieleń.
  static const Color success = Color(0xFF10B981);
  static const Color successSurfaceLight = Color(0xFFECFDF5);
  static const Color successSurfaceDark = Color(0xFF064E3B);

  /// Błąd / błędna odpowiedź — Koralowa czerwień.
  static const Color error = Color(0xFFEF4444);
  static const Color errorContainerLight = Color(0xFFFEE2E2);
  static const Color errorSurfaceLight = Color(0xFFFEF2F2);
  static const Color errorContainerDark = Color(0xFF450A0A);
  static const Color errorSurfaceDark = Color(0xFF2E1418);
  static const Color onErrorContainerLight = Color(0xFF991B1B);
  static const Color onErrorContainerDark = Color(0xFFFECACA);

  /// Ostrzeżenie / wskazówka — Bursztynowy.
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSurfaceLight = Color(0xFFFFFBEB);
  static const Color warningSurfaceDark = Color(0xFF2D220E);

  /// Akcenty subskrypcji PRO Gold.
  static const Color proPurple = Color(0xFF8B5CF6);
  static const Color proGold = Color(0xFFF59E0B);
  static const Color proContainerLight = Color(0xFFEDE9FE);
  static const Color proContainerDark = Color(0xFF2E1065);
  static const Color onProContainerLight = Color(0xFF5B21B6);
  static const Color onProContainerDark = Color(0xFFDDD6FE);

  /// Gradient dla kart, badge'y i przycisków PRO.
  static const LinearGradient proGradient = LinearGradient(
    colors: [proPurple, proGold],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ---------------------------------------------------------------------------
  // Motyw jasny (Light — Daylight Precision 2026: Linear / Stripe / Apple HIG)
  // ---------------------------------------------------------------------------

  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightCanvasSubtle = Color(0xFFF1F5F9);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFF1F5F9);
  static const Color lightSurfaceHover = Color(0xFFEFF6FF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightBorderStrong = Color(0xFFCBD5E1);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF64748B);
  static const Color lightTextCaption = Color(0xFF475569);

  /// Wielowarstwowy cień Daylight Precision dla kart w motywie jasnym
  /// (mikro-cień kontaktowy + miękka poświata ambientowa w stylu Stripe/Apple).
  static const List<BoxShadow> lightCardShadows = <BoxShadow>[
    BoxShadow(
      color: Color(0x070F172A),
      blurRadius: 3,
      offset: Offset(0, 1),
    ),
    BoxShadow(
      color: Color(0x0B0F172A),
      blurRadius: 18,
      spreadRadius: -2,
      offset: Offset(0, 6),
    ),
  ];

  /// Wyrazisty cień dla kart Hero i elementów interaktywnych (hover/active) w motywie jasnym.
  static const List<BoxShadow> lightHeroShadows = <BoxShadow>[
    BoxShadow(
      color: Color(0x0A2563EB),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
    BoxShadow(
      color: Color(0x140F172A),
      blurRadius: 28,
      spreadRadius: -4,
      offset: Offset(0, 10),
    ),
  ];

  // ---------------------------------------------------------------------------
  // Motyw ciemny (Dark — OLED friendly)
  // ---------------------------------------------------------------------------

  static const Color darkBackground = Color(0xFF0B0F19);
  static const Color darkCard = Color(0xFF111827);
  static const Color darkSurfaceElevated = Color(0xFF1F2937);
  static const Color darkBorder = Color(0xFF1E293B);
  static const Color darkBorderStrong = Color(0xFF334155);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  /// Zwraca tokeny kolorystyczne dopasowane do bieżącej jasności motywu.
  static AppColorExtension of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppColorExtension>() ??
        (theme.brightness == Brightness.dark
            ? AppColorExtension.dark
            : AppColorExtension.light);
  }
}

/// Semantyczne tokeny kolorystyczne podpinane jako [ThemeExtension].
@immutable
class AppColorExtension extends ThemeExtension<AppColorExtension> {
  final Color background;
  final Color card;
  final Color surfaceElevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color primary;
  final Color primaryText;
  final Color secondary;
  final Color secondaryText;
  final Color success;
  final Color successText;
  final Color successSurface;
  final Color error;
  final Color errorSurface;
  final Color warning;
  final Color warningText;
  final Color warningSurface;
  final Color textCaption;
  final Color proPurple;
  final Color proGold;
  final LinearGradient proGradient;

  const AppColorExtension({
    required this.background,
    required this.card,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.primary,
    required this.primaryText,
    required this.secondary,
    required this.secondaryText,
    required this.success,
    required this.successText,
    required this.successSurface,
    required this.error,
    required this.errorSurface,
    required this.warning,
    required this.warningText,
    required this.warningSurface,
    required this.textCaption,
    required this.proPurple,
    required this.proGold,
    required this.proGradient,
  });

  static const AppColorExtension light = AppColorExtension(
    background: AppColors.lightBackground,
    card: AppColors.lightCard,
    surfaceElevated: AppColors.lightSurfaceElevated,
    border: AppColors.lightBorder,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    primary: AppColors.primary,
    primaryText: Color(0xFF1D4ED8),
    secondary: AppColors.secondary,
    secondaryText: Color(0xFF0369A1),
    success: AppColors.success,
    successText: Color(0xFF047857),
    successSurface: AppColors.successSurfaceLight,
    error: AppColors.error,
    errorSurface: AppColors.errorSurfaceLight,
    warning: AppColors.warning,
    warningText: Color(0xFFB45309),
    warningSurface: AppColors.warningSurfaceLight,
    textCaption: Color(0xFF475569),
    proPurple: AppColors.proPurple,
    proGold: AppColors.proGold,
    proGradient: AppColors.proGradient,
  );

  static const AppColorExtension dark = AppColorExtension(
    background: AppColors.darkBackground,
    card: AppColors.darkCard,
    surfaceElevated: AppColors.darkSurfaceElevated,
    border: AppColors.darkBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    primary: AppColors.primary,
    primaryText: Color(0xFF60A5FA),
    secondary: AppColors.secondary,
    secondaryText: Color(0xFF38BDF8),
    success: AppColors.success,
    successText: Color(0xFF34D399),
    successSurface: AppColors.successSurfaceDark,
    error: AppColors.error,
    errorSurface: AppColors.errorSurfaceDark,
    warning: AppColors.warning,
    warningText: Color(0xFFFBBF24),
    warningSurface: AppColors.warningSurfaceDark,
    textCaption: Color(0xFFCBD5E1),
    proPurple: AppColors.proPurple,
    proGold: AppColors.proGold,
    proGradient: AppColors.proGradient,
  );

  @override
  AppColorExtension copyWith({
    Color? background,
    Color? card,
    Color? surfaceElevated,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? primary,
    Color? primaryText,
    Color? secondary,
    Color? secondaryText,
    Color? success,
    Color? successText,
    Color? successSurface,
    Color? error,
    Color? errorSurface,
    Color? warning,
    Color? warningText,
    Color? warningSurface,
    Color? textCaption,
    Color? proPurple,
    Color? proGold,
    LinearGradient? proGradient,
  }) {
    return AppColorExtension(
      background: background ?? this.background,
      card: card ?? this.card,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      primary: primary ?? this.primary,
      primaryText: primaryText ?? this.primaryText,
      secondary: secondary ?? this.secondary,
      secondaryText: secondaryText ?? this.secondaryText,
      success: success ?? this.success,
      successText: successText ?? this.successText,
      successSurface: successSurface ?? this.successSurface,
      error: error ?? this.error,
      errorSurface: errorSurface ?? this.errorSurface,
      warning: warning ?? this.warning,
      warningText: warningText ?? this.warningText,
      warningSurface: warningSurface ?? this.warningSurface,
      textCaption: textCaption ?? this.textCaption,
      proPurple: proPurple ?? this.proPurple,
      proGold: proGold ?? this.proGold,
      proGradient: proGradient ?? this.proGradient,
    );
  }

  @override
  AppColorExtension lerp(
    covariant ThemeExtension<AppColorExtension>? other,
    double t,
  ) {
    if (other is! AppColorExtension) {
      return this;
    }
    return AppColorExtension(
      background: Color.lerp(background, other.background, t) ?? background,
      card: Color.lerp(card, other.card, t) ?? card,
      surfaceElevated:
          Color.lerp(surfaceElevated, other.surfaceElevated, t) ??
              surfaceElevated,
      border: Color.lerp(border, other.border, t) ?? border,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      primaryText: Color.lerp(primaryText, other.primaryText, t) ?? primaryText,
      secondary: Color.lerp(secondary, other.secondary, t) ?? secondary,
      secondaryText:
          Color.lerp(secondaryText, other.secondaryText, t) ?? secondaryText,
      success: Color.lerp(success, other.success, t) ?? success,
      successText: Color.lerp(successText, other.successText, t) ?? successText,
      successSurface:
          Color.lerp(successSurface, other.successSurface, t) ?? successSurface,
      error: Color.lerp(error, other.error, t) ?? error,
      errorSurface:
          Color.lerp(errorSurface, other.errorSurface, t) ?? errorSurface,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      warningText: Color.lerp(warningText, other.warningText, t) ?? warningText,
      warningSurface:
          Color.lerp(warningSurface, other.warningSurface, t) ?? warningSurface,
      textCaption: Color.lerp(textCaption, other.textCaption, t) ?? textCaption,
      proPurple: Color.lerp(proPurple, other.proPurple, t) ?? proPurple,
      proGold: Color.lerp(proGold, other.proGold, t) ?? proGold,
      proGradient:
          LinearGradient.lerp(proGradient, other.proGradient, t) ?? proGradient,
    );
  }
}

/// Wygodny dostęp do tokenów kolorystycznych przez `context.appColors`.
extension AppColorsBuildContext on BuildContext {
  AppColorExtension get appColors => AppColors.of(this);
}

