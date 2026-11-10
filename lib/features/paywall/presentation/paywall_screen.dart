import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Pełnoekranowy ekran subskrypcji PRO (7,99 PLN) prezentowany w trybie modalnym / pełnoekranowym.
class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key});

  static const List<({IconData icon, String title, String subtitle})>
      _proFeatures = [
    (
      icon: CupertinoIcons.sparkles,
      title: 'Asystent AI i analiza błędów',
      subtitle: 'Wyjaśnienia trudnych pytań WORD oraz wykrywanie słabych stron.',
    ),
    (
      icon: CupertinoIcons.wifi_slash,
      title: 'Pełny tryb offline',
      subtitle: 'Dostęp do bazy 3500+ pytań oraz taryfikatora i znaków bez sieci.',
    ),
    (
      icon: CupertinoIcons.chart_bar_alt_fill,
      title: 'Zaawansowane statystyki postępów',
      subtitle: 'Szczegółowa gotowość egzaminacyjna i symulacje bez limitów.',
    ),
    (
      icon: CupertinoIcons.checkmark_shield_fill,
      title: 'Brak reklam i rozpraszaczy',
      subtitle: 'Czyste środowisko nauki zaprojektowane pod zdanie za pierwszym razem.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final rawWidth = MediaQuery.of(context).size.width;
    final uiWidth = rawWidth > 600 ? 600.0 : rawWidth;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.xmark),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/profile');
            }
          },
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: uiWidth,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          colorScheme.primaryContainer,
                          colorScheme.secondaryContainer,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            CupertinoIcons.rosette,
                            size: 36,
                            color: colorScheme.onPrimary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          T.t('Nauka Jazdy PRO'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          T.t(
                            'Odblokuj pełne przygotowanie do egzaminu państwowego WORD.',
                          ),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontFamily: 'Inter',
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surface,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            T.t('7,99 PLN / miesiąc'),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w800,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  for (final item in _proFeatures)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer
                                  .withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              item.icon,
                              size: 20,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  T.t(item.title),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  T.t(item.subtitle),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontFamily: 'Inter',
                                    color: colorScheme.onSurfaceVariant,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 20),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            T.t(
                              'Zakupy w aplikacji (StoreKit) zostaną podłączone przed publikacją w App Store.',
                            ),
                          ),
                        ),
                      );
                    },
                    child: Text(
                      T.t('Aktywuj PRO za 7,99 PLN'),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

