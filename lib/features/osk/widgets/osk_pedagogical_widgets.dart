import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/data/osk_module_pedagogy_booster_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

/// Renderuje akapity teoretyczne slajdu OSK w czytelnej, 3-krokowej strukturze
/// z automatycznym wyróżnieniem kluczowych liczb, kodów znaków i operatorów prawnych.
class OskScannableTheorySteps extends StatelessWidget {
  final List<String> paragraphs;

  const OskScannableTheorySteps({
    super.key,
    required this.paragraphs,
  });

  static final RegExp _highlightPattern = RegExp(
    r'(\b(?:NIE\s+WOLNO|ZABRANIA\s+SIĘ|MUSISZ|BEZWZGLĘDNIE|WYŁĄCZNIE|ZAWSZE|NIGDY|PIESZY|PIESI|STOP|RKO|AED|DRL)\b|'
    r'(?<![A-Za-z0-9])(?:AT|BT|[A-GTPS])-\d{1,2}[a-zA-Z]?(?:/\d{1,2}[a-zA-Z]?)?(?![A-Za-z0-9])|'
    r'\b\d+(?:[.,–-]\d+)?\s*(?:km/h|m\b|cm\b|mm\b|t\b|kg\b|s\b|sekund\w*|minut\w*|godz\w*|lat\w*|pkt|zł|‰|%|:\s*\d+))',
  );

  static String _stepLabel(int index, int total) {
    if (total <= 1) return 'Kluczowe wyjaśnienie';
    return switch (index) {
      0 => 'Krok 1 • Zasada podstawowa',
      1 => 'Krok 2 • Warunki i wyjątki',
      _ => 'Krok ${index + 1} • Praktyczne detale',
    };
  }

  List<InlineSpan> _buildHighlightedSpans({
    required String text,
    required TextStyle baseStyle,
    required Color highlightColor,
    required Color dangerColor,
  }) {
    final List<InlineSpan> spans = <InlineSpan>[];
    int lastEnd = 0;

    for (final RegExpMatch match in _highlightPattern.allMatches(text)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, match.start)));
      }
      final String token = match.group(0)!;
      final String upper = token.toUpperCase();
      final bool isDanger = upper.contains('NIE WOLNO') ||
          upper.contains('ZABRANIA') ||
          upper.contains('NIGDY') ||
          upper == 'STOP';
      spans.add(
        TextSpan(
          text: token,
          style: baseStyle.copyWith(
            fontWeight: FontWeight.w700,
            color: isDanger ? dangerColor : highlightColor,
          ),
        ),
      );
      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd)));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    if (paragraphs.isEmpty) return const SizedBox.shrink();

    final AppColorExtension colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final TextStyle baseStyle = AppTypography.bodyLarge.copyWith(
      color: colors.textPrimary,
      height: 1.55,
    );
    final Color accentText =
        isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF);
    final Color dangerText =
        isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);

    if (paragraphs.length == 1) {
      return Text.rich(
        TextSpan(
          style: baseStyle,
          children: _buildHighlightedSpans(
            text: paragraphs.first,
            baseStyle: baseStyle,
            highlightColor: accentText,
            dangerColor: dangerText,
          ),
        ),
      );
    }

    return Column(
      key: const Key('osk_lecture_scannable_steps'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < paragraphs.length; i++) ...[
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: isDark
                  ? colors.surfaceElevated.withValues(alpha: 0.65)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _stepLabel(i, paragraphs.length),
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(
                    style: baseStyle,
                    children: _buildHighlightedSpans(
                      text: paragraphs[i],
                      baseStyle: baseStyle,
                      highlightColor: accentText,
                      dangerColor: dangerText,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (i < paragraphs.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// Kompaktowy baner „Zrozum ten moduł w 15 sekund” + pigułki kluczowych liczb
/// wyświetlany na otwarciu modułu wykładowego.
class OskModuleMentalModelCard extends StatelessWidget {
  final OskModulePedagogyPack pack;
  final VoidCallback onOpenFullCheatSheet;

  const OskModuleMentalModelCard({
    super.key,
    required this.pack,
    required this.onOpenFullCheatSheet,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      key: const Key('osk_module_mental_model_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.primaryContainerDark.withValues(alpha: 0.55)
            : const Color(0xFFF0F9FF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.secondary.withValues(alpha: isDark ? 0.45 : 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints headerConstraints) {
              final bool stackHeader = headerConstraints.maxWidth < 540;
              final Widget titleRow = Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.bolt_rounded,
                      size: 20,
                      color: isDark ? colors.secondary : const Color(0xFF0369A1),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Zrozum cały moduł po ludzku w 15 sekund',
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              );
              final Widget actionBtn = TextButton.icon(
                key: const Key('osk_module_open_scenarios_inline_btn'),
                onPressed: onOpenFullCheatSheet,
                icon: const Icon(Icons.directions_car_filled_rounded, size: 16),
                label: const Text('2 Scenariusze z drogi + Ściąga'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                ),
              );

              if (stackHeader) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleRow,
                    const SizedBox(height: 4),
                    actionBtn,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: titleRow),
                  const SizedBox(width: 8),
                  actionBtn,
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            pack.simpleMentalModelPl,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textPrimary,
              height: 1.48,
            ),
          ),
          if (pack.quickFacts.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final OskQuickFactPill fact in pack.quickFacts)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? colors.card : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colors.border),
                    ),
                    child: RichText(
                      text: TextSpan(
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.textSecondary,
                        ),
                        children: [
                          TextSpan(text: '${fact.labelPl}: '),
                          TextSpan(
                            text: fact.valuePl,
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Interaktywny Warsztat Praktyczny Modułu: 2 scenariusze decyzyjne zza kierownicy
/// („Widzisz na drodze → Sprawdź decyzję → Błąd amatora vs 3 kroki kierowcy”)
/// oraz bezpośredni przycisk uruchomienia symulatora 2D.
class OskModulePracticalWorkshopCard extends StatefulWidget {
  final OskModulePedagogyPack pack;

  const OskModulePracticalWorkshopCard({
    super.key,
    required this.pack,
  });

  @override
  State<OskModulePracticalWorkshopCard> createState() =>
      _OskModulePracticalWorkshopCardState();
}

class _OskModulePracticalWorkshopCardState
    extends State<OskModulePracticalWorkshopCard> {
  int _selectedScenarioIndex = 0;
  final Set<String> _revealedScenarioIds = <String>{};

  void _openSimulator(BuildContext context, String routePath) {
    HapticService.lightImpact();
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(routePath);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final List<OskPracticalRoadScenario> scenarios =
        widget.pack.practicalScenarios;
    final int safeIndex = scenarios.isEmpty
        ? 0
        : _selectedScenarioIndex.clamp(0, scenarios.length - 1);
    final OskPracticalRoadScenario? activeScenario =
        scenarios.isEmpty ? null : scenarios[safeIndex];
    final bool isRevealed = activeScenario != null &&
        _revealedScenarioIds.contains(activeScenario.id);
    final OskModuleInteractiveLabSpec lab = widget.pack.interactiveLab;

    return Container(
      key: const Key('osk_module_practical_workshop_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.directions_car_filled_rounded,
                  size: 19,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🎯 Praktyczny Trening Decyzji zza Kierownicy',
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Przećwicz realne sytuacje z ulicy i egzaminu WORD dla Modułu ${widget.pack.moduleNumber.toString().padLeft(2, '0')}',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (scenarios.length > 1) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (int i = 0; i < scenarios.length; i++)
                  ChoiceChip(
                    key: Key('osk_practical_scenario_tab_$i'),
                    label: Text('Sytuacja ${i + 1} na drodze'),
                    selected: i == safeIndex,
                    onSelected: (_) {
                      HapticService.selectionClick();
                      setState(() {
                        _selectedScenarioIndex = i;
                      });
                    },
                  ),
              ],
            ),
          ],
          if (activeScenario != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: isDark ? colors.card : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    activeScenario.titlePl,
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '👁️ Widzisz przez szybę: ${activeScenario.cockpitSituationPl}',
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textPrimary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.primaryContainerDark
                          : const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '❓ Pytanie decyzyjne: ${activeScenario.decisionPromptPl}',
                      style: AppTypography.labelLarge.copyWith(
                        color: isDark
                            ? colors.textPrimary
                            : const Color(0xFF1E3A8A),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (!isRevealed)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: Key(
                          'osk_reveal_scenario_solution_${activeScenario.id}',
                        ),
                        onPressed: () {
                          HapticService.selectionClick();
                          setState(() {
                            _revealedScenarioIds.add(activeScenario.id);
                          });
                        },
                        icon: const Icon(Icons.visibility_rounded, size: 18),
                        label: const Text(
                          'Pomyślałem! Pokaż prawidłowy manewr krok po kroku',
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    )
                  else ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.errorSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colors.error.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        '❌ Typowy błąd amatora: ${activeScenario.amateurMistakePl}',
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textPrimary,
                          height: 1.42,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.successSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.success.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '✅ Prawidłowy odruch kierowcy (3 kroki):',
                            style: AppTypography.labelLarge.copyWith(
                              color: isDark
                                  ? AppColors.success
                                  : const Color(0xFF065F46),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          for (final String step
                              in activeScenario.proDriverStepsPl) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                step,
                                style: AppTypography.bodySmall.copyWith(
                                  color: colors.textPrimary,
                                  height: 1.42,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Text(
                            '💡 Dlaczego to działa: ${activeScenario.whyItWorksPl}',
                            style: AppTypography.labelMedium.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? colors.card : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '🔬 ${lab.badgeLabelPl}',
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        lab.titlePl,
                        style: AppTypography.labelLarge.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  lab.descriptionPl,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: const Key('osk_module_interactive_lab_btn'),
                  onPressed: () => _openSimulator(context, lab.routePath),
                  icon: const Icon(Icons.play_circle_fill_rounded, size: 18),
                  label: Text(lab.ctaLabelPl),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Otwiera czystą 1-ekranową „Pigułkę Modułu w 60 sekund” (Model Myślowy + Liczby +
/// 2 Scenariusze z drogi + Złote Zasady wszystkich slajdów) przed testem lub w trakcie nauki.
Future<void> showOskModuleCheatSheetModal(
  BuildContext context, {
  required OskModule module,
  ValueChanged<int>? onJumpToSlide,
}) {
  HapticService.lightImpact();
  final OskModulePedagogyPack? pack =
      OskModulePedagogyBoosterCatalog.forModule(module.moduleNumber);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheetContext) {
      final AppColorExtension colors = sheetContext.appColors;
      final String padded = module.moduleNumber.toString().padLeft(2, '0');

      return Container(
        key: const Key('osk_module_cheatsheet_sheet'),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.86,
        ),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
              child: Row(
                children: [
                  Icon(Icons.bolt_rounded, color: colors.primary, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '⚡ Pigułka i Praktyka • Moduł $padded',
                          style: AppTypography.titleLarge.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          module.titlePl,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Zamknij ściągę modułu',
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: colors.border),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (pack != null) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '🧠 Esencja modułu po ludzku',
                            style: AppTypography.titleSmall.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            pack.simpleMentalModelPl,
                            style: AppTypography.bodyMedium.copyWith(
                              color: colors.textPrimary,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    OskModulePracticalWorkshopCard(pack: pack),
                    const SizedBox(height: 20),
                  ],
                  Text(
                    '💡 Złote zasady ze wszystkich slajdów (${module.slides.length})',
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (int i = 0; i < module.slides.length; i++) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: onJumpToSlide == null
                          ? null
                          : () {
                              Navigator.of(sheetContext).pop();
                              onJumpToSlide(i);
                            },
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: colors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Slajd ${i + 1}: ${module.slides[i].titlePl}',
                              style: AppTypography.labelLarge.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              module.slides[i].keyRuleHighlightPl,
                              style: AppTypography.bodySmall.copyWith(
                                color: colors.textPrimary,
                                height: 1.42,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (i < module.slides.length - 1) const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
