import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/learning/exam_traps_screen.dart';
import 'package:nauka_jazdy/features/learning/flashcards_screen.dart';
import 'package:nauka_jazdy/features/learning/question_search_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_ai_mistake_clinic_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_legal_glossary_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/specialist/osk_motorcycle_specialist_module_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/specialist/osk_professional_truck_bus_module_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/specialist/osk_tractor_trailer_module_screen.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Callback nawigacji do trasy lub widżetu zapasowego dla narzędzi szybkiego treningu.
typedef QuickTrainingRouteNavigator = Future<void> Function(
  String route,
  WidgetBuilder fallbackBuilder,
);

/// Specyfikacja pojedynczej karty narzędzia w hubie Szybki Trening (`/learn`).
@immutable
class QuickTrainingToolItem {
  final Key cardKey;
  final String route;
  final String title;
  final String subtitle;
  final String badge;
  final IconData icon;
  final Color accentColor;
  final bool isRecommended;
  final VoidCallback onTap;

  const QuickTrainingToolItem({
    required this.cardKey,
    required this.route,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.accentColor,
    this.isRecommended = false,
    required this.onTap,
  });
}

/// Widok sub-zakładki **„3. Szybki Trening”** wewnątrz centrum `/learn`.
///
/// Prezentuje w dwóch przejrzystych sekcjach:
/// - **Sekcja A:** Intensywny Trening Egzaminacyjny (Fiszki SM-2, Top 100 Pułapek WORD,
///   Klinika Błędów AI, Zaawansowana Wyszukiwarka 3 549 Pytań).
/// - **Sekcja B:** Moduły Specjalistyczne Kategorii i Obcokrajowców
///   (Kat. A/A1/A2/AM, Kat. C/C+E/D, Kat. T/B+E, Słownik Pojęć PL ↔ UA/EN/DE).
class QuickTrainingHubView extends StatelessWidget {
  final String licenseCode;
  final bool? isTablet;
  final VoidCallback? onOpenTraps;
  final QuickTrainingRouteNavigator? onNavigate;
  final EdgeInsetsGeometry padding;

  const QuickTrainingHubView({
    super.key,
    required this.licenseCode,
    this.isTablet,
    this.onOpenTraps,
    this.onNavigate,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 28),
  });

  Future<void> _navigateTo(
    BuildContext context,
    String route,
    WidgetBuilder fallbackBuilder,
  ) async {
    final QuickTrainingRouteNavigator? customNavigator = onNavigate;
    if (customNavigator != null) {
      await customNavigator(route, fallbackBuilder);
      return;
    }
    HapticService.lightImpact();
    final GoRouter? goRouter = GoRouter.maybeOf(context);
    if (goRouter != null) {
      await goRouter.push(route);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: fallbackBuilder),
    );
  }

  List<QuickTrainingToolItem> _buildIntensiveTools(BuildContext context) {
    return <QuickTrainingToolItem>[
      QuickTrainingToolItem(
        cardKey: const Key('learn_quick_flashcards_card'),
        route: '/learn/flashcards',
        title: T.pick(
          pl: 'Szybkie Fiszki Egzaminacyjne PoRD 2026',
          en: 'PoRD 2026 Exam Flashcards',
          de: 'Prüfungskarten StVO 2026',
          uk: 'Екзаменаційні картки PoRD 2026',
        ),
        subtitle: T.pick(
          pl: 'Powtórki SM-2 z podstawą prawną i oficjalnymi znakami SVG',
          en: 'SM-2 spaced repetition with legal basis and official SVG signs',
          de: 'SM-2 Wiederholung mit Rechtsgrundlage und SVG-Zeichen',
          uk: 'Повторення SM-2 із правовою основою та знаками SVG',
        ),
        badge: 'SM-2',
        icon: Icons.style_rounded,
        accentColor: AppColors.primary,
        onTap: () => _navigateTo(
          context,
          '/learn/flashcards',
          (_) => const FlashcardsScreen(),
        ),
      ),
      QuickTrainingToolItem(
        cardKey: const Key('learn_quick_traps_card'),
        route: '/learn/traps',
        title: T.pick(
          pl: 'Top 100 Pułapek Egzaminacyjnych WORD',
          en: 'Top 100 WORD Exam Traps',
          de: 'Top 100 WORD-Prüfungsfallen',
          uk: 'Топ 100 екзаменаційних пасток WORD',
        ),
        subtitle: T.pick(
          pl: 'Wyselekcjonowane najtrudniejsze pytania za 3 pkt dla kat. $licenseCode',
          en: 'Curated hardest 3-point trap questions for cat. $licenseCode',
          de: 'Ausgewählte 3-Punkte-Fallenfragen für Kl. $licenseCode',
          uk: 'Відібрані найскладніші питання за 3 бали для кат. $licenseCode',
        ),
        badge: T.pick(
          pl: '3 pkt • 100',
          en: '3 pts • 100',
          de: '3 Pkt • 100',
          uk: '3 бали • 100',
        ),
        icon: Icons.warning_amber_rounded,
        accentColor: AppColors.warning,
        onTap: () {
          if (onOpenTraps != null) {
            onOpenTraps!();
          } else {
            _navigateTo(
              context,
              '/learn/traps',
              (_) => const ExamTrapsScreen(),
            );
          }
        },
      ),
      QuickTrainingToolItem(
        cardKey: const Key('learn_quick_mistake_clinic_card'),
        route: '/osk/mistake-clinic',
        title: T.pick(
          pl: 'Klinika Błędów AI — Terapia Naprawcza 3 min',
          en: 'AI Mistake Clinic — 3-Min Repair Therapy',
          de: 'KI-Fehlerklinik — 3-Min-Therapie',
          uk: 'Клініка помилок AI — 3-хв терапія',
        ),
        subtitle: T.pick(
          pl: 'Diagnoza luk z bazy i 5 celowanych pytań naprawczych',
          en: 'Gap diagnosis and 5 targeted repair questions',
          de: 'Lückendiagnose und 5 gezielte Trainingsfragen',
          uk: 'Діагностика прогалин і 5 цільових питань',
        ),
        badge: 'AI • 3 min',
        icon: Icons.healing_rounded,
        accentColor: AppColors.error,
        onTap: () => _navigateTo(
          context,
          '/osk/mistake-clinic',
          (_) => const OskAiMistakeClinicScreen(),
        ),
      ),
      QuickTrainingToolItem(
        cardKey: const Key('learn_quick_search_card'),
        route: '/learn/search',
        title: T.pick(
          pl: 'Zaawansowana Wyszukiwarka 3 549 Pytań',
          en: 'Advanced Search of 3,549 Questions',
          de: 'Erweiterte Suche in 3.549 Fragen',
          uk: 'Розширений пошук серед 3 549 питань',
        ),
        subtitle: T.pick(
          pl: 'Szukaj po numerze Ministerstwa, kodzie znaku, punktach lub frazie',
          en: 'Filter by official ID, road sign code, points or keyword',
          de: 'Filtern nach offizieller ID, Zeichencode, Punkten oder Begriff',
          uk: 'Фільтруйте за ID, кодом знака, балами або фразою',
        ),
        badge: '3 549',
        icon: Icons.manage_search_rounded,
        accentColor: AppColors.secondary,
        onTap: () => _navigateTo(
          context,
          '/learn/search',
          (_) => const QuestionSearchScreen(),
        ),
      ),
    ];
  }

  List<QuickTrainingToolItem> _buildSpecialistTools(BuildContext context) {
    final String normalizedCode = licenseCode.trim().toUpperCase();
    return <QuickTrainingToolItem>[
      QuickTrainingToolItem(
        cardKey: const Key('learn_quick_motorcycle_card'),
        route: '/osk/motorcycle',
        title: T.pick(
          pl: 'Moduł Motocyklowy Kat. A / A1 / A2 / AM',
          en: 'Motorcycle Module Cat. A / A1 / A2 / AM',
          de: 'Motorrad-Modul Kl. A / A1 / A2 / AM',
          uk: 'Модуль мотоцикла кат. A / A1 / A2 / AM',
        ),
        subtitle: T.pick(
          pl: 'Przeciwskręt, ósemka, strój WORD i kalkulator mocy A2',
          en: 'Countersteering, figure-8, gear & A2 power calculator',
          de: 'Lenkimpuls, Acht, Schutzkleidung & A2-Rechner',
          uk: 'Контрруління, вісімка, екіпірування та калькулятор A2',
        ),
        badge: 'Kat. A',
        icon: Icons.two_wheeler_rounded,
        accentColor: AppColors.proPurple,
        isRecommended: normalizedCode == 'A',
        onTap: () => _navigateTo(
          context,
          '/osk/motorcycle',
          (_) => const OskMotorcycleSpecialistModuleScreen(),
        ),
      ),
      QuickTrainingToolItem(
        cardKey: const Key('learn_quick_truck_bus_card'),
        route: '/osk/truck-bus',
        title: T.pick(
          pl: 'Moduł Zawodowy Kat. C / C+E / D (Tachograf & Ładunki)',
          en: 'Pro Module Cat. C / C+E / D (Tachograph & Cargo)',
          de: 'Profimodul Kl. C / C+E / D (Tachograph & Ladung)',
          uk: 'Професійний модуль кат. C / C+E / D (Тахограф і вантаж)',
        ),
        subtitle: T.pick(
          pl: 'Tachograf WE 561/2006, mocowanie EN 12195-1 i naciski osi',
          en: 'Tachograph WE 561/2006, EN 12195-1 securing & axle loads',
          de: 'Fahrtenschreiber WE 561/2006, EN 12195-1 & Achslasten',
          uk: 'Тахограф WE 561/2006, кріплення EN 12195-1 і навантаження',
        ),
        badge: 'C / C+E / D',
        icon: Icons.local_shipping_rounded,
        accentColor: AppColors.primary,
        isRecommended: normalizedCode == 'C' || normalizedCode == 'D',
        onTap: () => _navigateTo(
          context,
          '/osk/truck-bus',
          (_) => const OskProfessionalTruckBusModuleScreen(),
        ),
      ),
      QuickTrainingToolItem(
        cardKey: const Key('learn_quick_tractor_card'),
        route: '/osk/tractor-trailer',
        title: T.pick(
          pl: 'Moduł Przyczep i Ciągników Kat. T / B+E',
          en: 'Trailers & Tractors Module Cat. T / B+E',
          de: 'Anhänger & Traktoren Modul Kl. T / B+E',
          uk: 'Модуль причепів і тракторів кат. T / B+E',
        ),
        subtitle: T.pick(
          pl: 'Relacje mas art. 62 PoRD, sprzęganie pneumatyczne i limity',
          en: 'Mass ratios art. 62, pneumatic coupling & speed limits',
          de: 'Masseverhältnisse Art. 62, Druckluftkupplung & Limits',
          uk: 'Співвідношення мас ст. 62, пневмозчеплення та ліміти',
        ),
        badge: 'T / B+E',
        icon: Icons.agriculture_rounded,
        accentColor: AppColors.success,
        isRecommended: normalizedCode == 'T',
        onTap: () => _navigateTo(
          context,
          '/osk/tractor-trailer',
          (_) => const OskTractorTrailerModuleScreen(),
        ),
      ),
      QuickTrainingToolItem(
        cardKey: const Key('learn_quick_glossary_card'),
        route: '/osk/glossary',
        title: T.pick(
          pl: 'Słownik Pojęć i Tryb Dwujęzyczny PL ↔ UA/EN/DE',
          en: 'Legal Glossary & Bilingual Mode PL ↔ UA/EN/DE',
          de: 'Fachwörterbuch & Zweisprachig PL ↔ UA/EN/DE',
          uk: 'Словник термінів і двомовний режим PL ↔ UA/EN/DE',
        ),
        subtitle: T.pick(
          pl: '144 pojęcia kodeksowe i komendy egzaminatora WORD',
          en: '144 traffic law terms & Polish WORD examiner commands',
          de: '144 Verkehrsbegriffe & polnische Prüfungskommandos',
          uk: '144 юридичні терміни та команди екзаменатора WORD',
        ),
        badge: '4 języki',
        icon: Icons.translate_rounded,
        accentColor: AppColors.secondary,
        onTap: () => _navigateTo(
          context,
          '/osk/glossary',
          (_) => const OskLegalGlossaryScreen(),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool wideLayout = isTablet ?? MediaQuery.sizeOf(context).width > 600;
    final List<QuickTrainingToolItem> intensiveTools =
        _buildIntensiveTools(context);
    final List<QuickTrainingToolItem> specialistTools =
        _buildSpecialistTools(context);

    return FocusTraversalGroup(
      child: SingleChildScrollView(
        key: const Key('learn_quick_training_view'),
        padding: padding,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: wideLayout ? 920 : 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KeyedSubtree(
                  key: const Key('quick_training_section_intensive'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _QuickTrainingSectionHeader(
                        title: T.pick(
                          pl: 'Intensywny Trening Egzaminacyjny',
                          en: 'Intensive Exam Training',
                          de: 'Intensives Prüfungstraining',
                          uk: 'Інтенсивна підготовка до іспиту',
                        ),
                        subtitle: T.pick(
                          pl: 'Narzędzia szybkiej powtórki przed egzaminem teoretycznym WORD',
                          en: 'Focused practice tools before your WORD theory exam',
                          de: 'Gezielte Übungstools vor deiner Theorieprüfung',
                          uk: 'Інструменти швидкого повторення перед теорією WORD',
                        ),
                        countLabel: T.pick(
                          pl: '4 narzędzia',
                          en: '4 tools',
                          de: '4 Tools',
                          uk: '4 інструменти',
                        ),
                        color: colors.primary,
                      ),
                      const SizedBox(height: 12),
                      _QuickTrainingCardsGrid(
                        items: intensiveTools,
                        isTablet: wideLayout,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                KeyedSubtree(
                  key: const Key('quick_training_section_specialist'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _QuickTrainingSectionHeader(
                        title: T.pick(
                          pl: 'Moduły Specjalistyczne Kategorii i Obcokrajowców',
                          en: 'Specialist Category Modules & Bilingual Support',
                          de: 'Fachmodule für Klassen & Mehrsprachigkeit',
                          uk: 'Спеціалізовані модулі категорій та іноземців',
                        ),
                        subtitle: T.pick(
                          pl: 'Rozszerzone szkolenia dla kategorii A, C, D, T oraz tryb PL ↔ UA/EN/DE',
                          en: 'Dedicated training for A, C, D, T categories and PL ↔ UA/EN/DE mode',
                          de: 'Spezialmodule für Klassen A, C, D, T sowie PL ↔ UA/EN/DE',
                          uk: 'Спеціальні модулі для категорій A, C, D, T і PL ↔ UA/EN/DE',
                        ),
                        countLabel: T.pick(
                          pl: '4 moduły',
                          en: '4 modules',
                          de: '4 Module',
                          uk: '4 модулі',
                        ),
                        color: AppColors.proPurple,
                      ),
                      const SizedBox(height: 12),
                      _QuickTrainingCardsGrid(
                        items: specialistTools,
                        isTablet: wideLayout,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickTrainingSectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String countLabel;
  final Color color;

  const _QuickTrainingSectionHeader({
    required this.title,
    required this.subtitle,
    required this.countLabel,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 4,
          height: 32,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.titleMedium.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: isDark ? colors.surfaceElevated : colors.card,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: colors.border),
          ),
          child: Text(
            countLabel,
            style: AppTypography.labelSmall.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickTrainingCardsGrid extends StatelessWidget {
  final List<QuickTrainingToolItem> items;
  final bool isTablet;

  const _QuickTrainingCardsGrid({
    required this.items,
    required this.isTablet,
  });

  @override
  Widget build(BuildContext context) {
    if (!isTablet) {
      return Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _QuickTrainingToolCard(item: items[i]),
          ],
        ],
      );
    }

    final int rowCount = (items.length / 2).ceil();
    return Column(
      children: [
        for (int row = 0; row < rowCount; row++) ...[
          if (row > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _QuickTrainingToolCard(item: items[row * 2]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: (row * 2 + 1) < items.length
                      ? _QuickTrainingToolCard(item: items[row * 2 + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _QuickTrainingToolCard extends StatelessWidget {
  final QuickTrainingToolItem item;

  const _QuickTrainingToolCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    final Color iconBgColor = item.accentColor.withValues(
      alpha: isDark ? 0.18 : 0.11,
    );
    final Color iconBorderColor = item.accentColor.withValues(
      alpha: isDark ? 0.34 : 0.22,
    );
    final Color badgeBgColor = item.accentColor.withValues(
      alpha: isDark ? 0.18 : 0.10,
    );

    return AppCard(
      key: item.cardKey,
      onTap: item.onTap,
      borderRadius: 18,
      pressedScale: reduceMotion ? 1.0 : 0.985,
      borderColor: item.isRecommended
          ? item.accentColor.withValues(alpha: isDark ? 0.55 : 0.45)
          : colors.border,
      padding: const EdgeInsets.all(16),
      semanticButton: true,
      semanticLabel: '${item.title}, ${item.badge}',
      semanticHint: item.subtitle,
      excludeChildSemantics: false,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: iconBorderColor),
              ),
              child: Icon(
                item.icon,
                size: 22,
                color: item.accentColor,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: AppTypography.titleSmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBgColor,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: item.accentColor.withValues(
                              alpha: isDark ? 0.30 : 0.18,
                            ),
                          ),
                        ),
                        child: Text(
                          item.badge,
                          style: AppTypography.labelSmall.copyWith(
                            color: item.accentColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    item.subtitle,
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Icon(
                CupertinoIcons.chevron_forward,
                size: 16,
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
