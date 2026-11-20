import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Bezpiecznie otwiera dedykowany ekran prawny przez `GoRouter` (w pełnej aplikacji)
/// lub przez `Navigator.push` w izolowanych widokach / testach widgetów.
Future<void> openLegalScreen(
  BuildContext context, {
  required String routePath,
  required WidgetBuilder fallbackBuilder,
}) async {
  HapticService.selectionClick();
  final router = GoRouter.maybeOf(context);
  if (router != null) {
    await router.push<void>(routePath);
    return;
  }
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: fallbackBuilder),
  );
}

/// Wspólny układ pełnoekranowych dokumentów prawnych dostępnych w 100% offline.
class LegalDocumentScaffold extends StatelessWidget {
  final String title;
  final IconData heroIcon;
  final Color? accentColor;
  final String badgeText;
  final String headline;
  final String subtitle;
  final List<Widget> children;
  final String? referenceUrlTitle;
  final String? referenceUrl;

  const LegalDocumentScaffold({
    super.key,
    required this.title,
    required this.heroIcon,
    required this.badgeText,
    required this.headline,
    required this.subtitle,
    required this.children,
    this.accentColor,
    this.referenceUrlTitle,
    this.referenceUrl,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Color effectiveAccent = accentColor ?? colors.primary;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leadingWidth: 60,
        leading: AppBackButton(
          onPressed: () {
            HapticService.lightImpact();
            Navigator.of(context).maybePop();
          },
        ),
        centerTitle: false,
        titleSpacing: 4,
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.titleLarge.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: effectiveAccent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: effectiveAccent.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: effectiveAccent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                heroIcon,
                                color: effectiveAccent,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                badgeText,
                                style: AppTypography.labelMedium.copyWith(
                                  color: effectiveAccent,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          headline,
                          style: AppTypography.titleLarge.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          subtitle,
                          style: AppTypography.bodyMedium.copyWith(
                            color: colors.textSecondary,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...children,
                  if (referenceUrl != null &&
                      referenceUrl!.trim().isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    _LegalReferenceUrlCard(
                      title: referenceUrlTitle ?? title,
                      url: referenceUrl!,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      T.t('Dokument offline • Wersja 1.0 (2026)'),
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: BoxDecoration(
            color: colors.card,
            border: Border(
              top: BorderSide(color: colors.border),
            ),
          ),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('legal_close_button'),
                  onPressed: () {
                    HapticService.lightImpact();
                    Navigator.of(context).maybePop();
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    backgroundColor: colors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    T.t('Zamknij'),
                    style: AppTypography.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Karta pojedynczej sekcji dokumentu prawnego z ikoną, nagłówkiem i listą punktów.
class LegalSectionCard extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String heading;
  final List<String> paragraphs;
  final List<String> bullets;

  const LegalSectionCard({
    super.key,
    required this.icon,
    required this.heading,
    this.iconColor,
    this.paragraphs = const <String>[],
    this.bullets = const <String>[],
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Color effectiveIconColor = iconColor ?? colors.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(icon, size: 19, color: effectiveIconColor),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  heading,
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
          for (final paragraph in paragraphs) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              paragraph,
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
          if (bullets.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            for (final item in bullets)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: 7, right: 8),
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: effectiveIconColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        item,
                        style: AppTypography.bodyMedium.copyWith(
                          color: colors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _LegalReferenceUrlCard extends StatelessWidget {
  final String title;
  final String url;

  const _LegalReferenceUrlCard({
    required this.title,
    required this.url,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: AppTypography.labelMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          SelectableText(
            url,
            style: AppTypography.bodySmall.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () async {
                HapticService.selectionClick();
                await Clipboard.setData(ClipboardData(text: url));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(T.t('Skopiowano link do schowka.')),
                  ),
                );
              },
              icon: const Icon(CupertinoIcons.doc_on_doc, size: 15),
              label: Text(T.t('Kopiuj link')),
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
