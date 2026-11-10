import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Bezpieczny, przyjazny widget zastępczy renderowany przez `ErrorWidget.builder`
/// zamiast domyślnego czerwonego ekranu błędu Fluttera (działa nawet bez
/// `Scaffold`, `Material` lub `Directionality` w drzewie przodków).
class AppFriendlyErrorWidget extends StatelessWidget {
  final FlutterErrorDetails? details;
  final VoidCallback? onRefreshPressed;

  const AppFriendlyErrorWidget({
    super.key,
    this.details,
    this.onRefreshPressed,
  });

  @override
  Widget build(BuildContext context) {
    final Brightness brightness =
        MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light;
    final bool isDark = brightness == Brightness.dark;

    final Color bgColor =
        isDark ? const Color(0xFF121826) : const Color(0xFFF8FAFC);
    final Color cardColor =
        isDark ? const Color(0xFF1E293B) : const Color(0xFFFFFFFF);
    final Color borderColor =
        isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final Color textPrimary =
        isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    const Color accent = Color(0xFF2563EB);

    final Widget body = Container(
      key: const Key('global_friendly_error_widget'),
      color: bgColor,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.exclamationmark_triangle_fill,
                    size: 24,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  T.t('Coś poszło nie tak – spróbuj odświeżyć ekran'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                    decoration: TextDecoration.none,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Semantics(
                  button: true,
                  label: T.t('Odśwież ekran'),
                  child: GestureDetector(
                    key: const Key('global_error_refresh_button'),
                    onTap: () {
                      if (onRefreshPressed != null) {
                        onRefreshPressed!();
                        return;
                      }
                      final NavigatorState? navigator =
                          Navigator.maybeOf(context);
                      if (navigator != null && navigator.canPop()) {
                        navigator.pop();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            CupertinoIcons.arrow_clockwise,
                            size: 16,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              T.t('Odśwież ekran'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (Directionality.maybeOf(context) != null) {
      return body;
    }
    return Directionality(
      textDirection: TextDirection.ltr,
      child: body,
    );
  }
}
