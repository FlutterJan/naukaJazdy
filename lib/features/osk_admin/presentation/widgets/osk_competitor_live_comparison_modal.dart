import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';

/// Callback wywoływany po kliknięciu przycisku „▶ Pokaż tę funkcję na żywo”.
typedef OskLiveModuleLauncher = void Function(
  String route,
  OskCompetitorScenario scenario,
);

/// Pojedynczy scenariusz porównawczy w interaktywnej porównywarce OSK.
@immutable
class OskCompetitorScenario {
  final String id;
  final int stepNumber;
  final String contextTag;
  final String title;
  final String legacyDescription;
  final List<String> legacyPainPoints;
  final String ourDescription;
  final List<String> ourHighlights;
  final String liveModuleRoute;
  final String liveModuleLabel;
  final IconData icon;

  const OskCompetitorScenario({
    required this.id,
    required this.stepNumber,
    required this.contextTag,
    required this.title,
    required this.legacyDescription,
    required this.legacyPainPoints,
    required this.ourDescription,
    required this.ourHighlights,
    required this.liveModuleRoute,
    required this.liveModuleLabel,
    required this.icon,
  });
}

/// Katalog 5 kluczowych scenariuszy porównawczych na spotkania z właścicielami i wykładowcami OSK.
abstract final class OskCompetitorComparisonCatalog {
  static const String legacyColumnTitle =
      'Tradycyjny Program / Płyty / Stare Kody Online';
  static const String ourColumnTitle =
      'Nauka Jazdy OSK 2026 (Web + iOS + Android + AI)';

  static const List<OskCompetitorScenario> scenarios = <OskCompetitorScenario>[
    OskCompetitorScenario(
      id: 'night_intersection_help',
      stepNumber: 1,
      contextTag: '22:00 w domu',
      title: 'Kursant nie rozumie pytania ze skrzyżowaniem o 22:00 w domu',
      legacyDescription:
          'Zakuwa odpowiedź na pamięć albo męczy instruktora telefonami i w trakcie jazdy.',
      legacyPainPoints: <String>[
        'Suchy cytat z ustawy bez wyjaśnienia dlaczego',
        'Instruktor traci czas z jazdy praktycznej na tłumaczenie teorii',
        'Powtarzanie tych samych błędów na egzaminie WORD',
      ],
      ourDescription:
          'Klika ✨ Zapytaj AI Instruktora + otwiera Symulator Skrzyżowań 2D + widzi Oficjalne Znaki 1:1 SVG.',
      ourHighlights: <String>[
        '✨ Zapytaj AI Instruktora',
        'Symulator Skrzyżowań 2D',
        'Oficjalne Znaki 1:1 SVG',
      ],
      liveModuleRoute: '/osk/intersection-lab',
      liveModuleLabel: 'Symulator Skrzyżowań 2D',
      icon: Icons.alt_route_rounded,
    ),
    OskCompetitorScenario(
      id: 'office_qr_access',
      stepNumber: 2,
      contextTag: 'Biuro OSK',
      title: 'Wydanie dostępu nowemu kursantowi w biurze OSK',
      legacyDescription:
          'Zamawianie paczek zdrapek kurierem za 20–29 zł/szt., ręczne spisywanie i czekanie na dostawę.',
      legacyPainPoints: <String>[
        'Koszt zakupu zdrapek: 20–29 zł za każdego kursanta',
        'Brak brandingu szkoły jazdy na materiałach kursanta',
        'Zamrożona gotówka w paczkach kodów w szufladzie',
      ],
      ourDescription:
          'Wygenerowanie i wydruk kart z kodem QR i logiem szkoły w 5 sekund za ułamek ceny.',
      ourHighlights: <String>[
        'Karty startowe A4 z kodem QR',
        'Logo i nazwa Twojego OSK',
        'Gotowe w 5 sekund bez kuriera',
      ],
      liveModuleRoute: '/osk-admin',
      liveModuleLabel: 'Generator Kodów QR OSK',
      icon: Icons.qr_code_2_rounded,
    ),
    OskCompetitorScenario(
      id: 'first_car_drive_readiness',
      stepNumber: 3,
      contextTag: 'Przed 1. jazdą',
      title: 'Dopuszczenie kursanta do pierwszej jazdy w aucie',
      legacyDescription:
          'Instruktor nie wie, czy kursant cokolwiek umie i które przepisy sprawiają mu największy problem.',
      legacyPainPoints: <String>[
        'Brak weryfikacji gotowości przed wyjazdem na miasto',
        'Stres i gwałtowne hamowania na 1. godzinie jazdy',
        'Brak wglądu w trudne działy kursanta',
      ],
      ourDescription:
          'Cyfrowa Przepustka do Auta + Raport Diagnostyczny AI dla Instruktora przed 1. jazdą.',
      ourHighlights: <String>[
        'Przepustka do Auta',
        'Raport Diagnostyczny AI dla Instruktora przed 1. jazdą',
        'Wymóg 68/74 pkt z egzaminu',
      ],
      liveModuleRoute: '/osk/car-pass',
      liveModuleLabel: 'Przepustka do Auta',
      icon: Icons.verified_user_rounded,
    ),
    OskCompetitorScenario(
      id: 'starostwo_control_export',
      stepNumber: 4,
      contextTag: 'Kontrola Starostwa',
      title: 'Kontrola ze Starostwa / Wydziału Komunikacji',
      legacyDescription:
          'Szukanie papierowych kartek z egzaminów wewnętrznych po segregatorach i ręczne przepisywanie list.',
      legacyPainPoints: <String>[
        'Rozproszone wydruki i nieczytelne podpisy',
        'Ryzyko braków w dokumentacji 32 pytań egzaminu',
        'Godziny przygotowań przed wizytą urzędnika',
      ],
      ourDescription:
          '1 kliknięcie: Eksportuj Teczkę Kontrolną A4 dla Starostwa z kompletem protokołów.',
      ourHighlights: <String>[
        'Eksportuj Teczkę Kontrolną A4 dla Starostwa',
        'Protokoły 32 pytań z sumą SHA-256',
        'Zbiorczy rejestr kursantów i grup',
      ],
      liveModuleRoute: '/osk/protocol',
      liveModuleLabel: 'Protokół & Teczka A4',
      icon: Icons.folder_copy_rounded,
    ),
    OskCompetitorScenario(
      id: 'foreign_student_support',
      stepNumber: 5,
      contextTag: 'Kursant obcojęzyczny',
      title: 'Kursant obcojęzyczny (Ukraina / English / Deutsch)',
      legacyDescription:
          'Dopłata za osobne podręczniki, brak tłumaczenia komend egzaminatora i bariera językowa na placu.',
      legacyPainPoints: <String>[
        'Dodatkowe koszty książek i osobnych dostępów',
        'Kursant nie rozumie polskich poleceń egzaminatora WORD',
        'Brak tłumaczeń tabliczek pod znakami (T-*)',
      ],
      ourDescription:
          '4 języki w standardzie + słownik polskich tabliczek i komend WORD w jednej aplikacji.',
      ourHighlights: <String>[
        '4 języki w standardzie (PL / UA / EN / DE)',
        'Słownik polskich tabliczek i komend WORD',
        'Lektor TTS w języku polskim i obcym',
      ],
      liveModuleRoute: '/osk/glossary',
      liveModuleLabel: 'Słownik & Komendy WORD',
      icon: Icons.translate_rounded,
    ),
  ];
}

/// Otwiera interaktywną porównywarkę na żywo „Stary Program OSK vs. Nauka Jazdy AI 2026”.
Future<void> showOskCompetitorLiveComparisonModal(
  BuildContext context, {
  OskLiveModuleLauncher? onShowLiveModule,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext dialogContext) {
      return OskCompetitorLiveComparisonModal(
        onShowLiveModule: onShowLiveModule,
      );
    },
  );
}

/// Interaktywna porównywarka na spotkania sprzedażowe z właścicielami i wykładowcami OSK.
class OskCompetitorLiveComparisonModal extends StatefulWidget {
  const OskCompetitorLiveComparisonModal({
    super.key,
    this.onShowLiveModule,
    this.scenarios = OskCompetitorComparisonCatalog.scenarios,
  });

  /// Opcjonalny callback przechwytujący otwarcie modułu na żywo (domyślnie używa `GoRouter`).
  final OskLiveModuleLauncher? onShowLiveModule;

  /// Lista scenariuszy do zaprezentowania w modalu.
  final List<OskCompetitorScenario> scenarios;

  @override
  State<OskCompetitorLiveComparisonModal> createState() =>
      _OskCompetitorLiveComparisonModalState();
}

class _OskCompetitorLiveComparisonModalState
    extends State<OskCompetitorLiveComparisonModal> {
  int? _selectedStepFilter;

  List<OskCompetitorScenario> get _visibleScenarios {
    if (_selectedStepFilter == null) {
      return widget.scenarios;
    }
    return widget.scenarios
        .where((OskCompetitorScenario s) => s.stepNumber == _selectedStepFilter)
        .toList(growable: false);
  }

  void _handleClose() {
    Navigator.of(context).maybePop();
  }

  void _handleLaunchLiveModule(OskCompetitorScenario scenario) {
    final OskLiveModuleLauncher? customLauncher = widget.onShowLiveModule;
    Navigator.of(context).maybePop();
    if (customLauncher != null) {
      customLauncher(scenario.liveModuleRoute, scenario);
      return;
    }
    final GoRouter? router = GoRouter.maybeOf(context);
    router?.push(scenario.liveModuleRoute);
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final MediaQueryData media = MediaQuery.of(context);
    final bool reduceMotion = media.disableAnimations;
    final Size screenSize = media.size;
    final bool isCompact = screenSize.width < 760;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): _handleClose,
      },
      child: FocusTraversalGroup(
        child: Dialog(
          key: const Key('osk_competitor_live_comparison_modal'),
          insetPadding: EdgeInsets.symmetric(
            horizontal: isCompact ? 12 : 28,
            vertical: isCompact ? 16 : 24,
          ),
          backgroundColor: colors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: colors.border),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 1120,
              maxHeight: screenSize.height * 0.9,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _buildHeader(colors, isCompact),
                _buildFilterBar(colors, reduceMotion, isCompact),
                Divider(height: 1, color: colors.border),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(isCompact ? 14 : 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        for (int i = 0; i < _visibleScenarios.length; i++) ...<Widget>[
                          _ScenarioComparisonCard(
                            scenario: _visibleScenarios[i],
                            isCompact: isCompact,
                            reduceMotion: reduceMotion,
                            onShowLive: () =>
                                _handleLaunchLiveModule(_visibleScenarios[i]),
                          ),
                          if (i < _visibleScenarios.length - 1)
                            const SizedBox(height: 16),
                        ],
                      ],
                    ),
                  ),
                ),
                _buildFooter(colors, isCompact),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppColorExtension colors, bool isCompact) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        isCompact ? 16 : 24,
        isCompact ? 16 : 20,
        isCompact ? 12 : 18,
        14,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.compare_arrows_rounded,
              color: colors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Stary Program OSK vs. Nauka Jazdy AI 2026',
                  style: (isCompact
                          ? AppTypography.titleLarge
                          : AppTypography.headlineSmall)
                      .copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Porównywarka na żywo na spotkania z właścicielami i wykładowcami szkół jazdy — kliknij dowolną funkcję, aby zaprezentować ją w aplikacji.',
                  maxLines: isCompact ? 2 : 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: 'Zamknij porównywarkę',
            child: IconButton(
              key: const Key('comparison_modal_close_btn'),
              onPressed: _handleClose,
              tooltip: 'Zamknij (Esc)',
              icon: Icon(Icons.close_rounded, color: colors.textSecondary),
              style: IconButton.styleFrom(
                minimumSize: const Size(48, 48),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(
    AppColorExtension colors,
    bool reduceMotion,
    bool isCompact,
  ) {
    final List<Widget> chips = <Widget>[
      _FilterChipButton(
        key: const Key('comparison_filter_all'),
        label: 'Wszystkie (${widget.scenarios.length})',
        selected: _selectedStepFilter == null,
        reduceMotion: reduceMotion,
        onTap: () => setState(() => _selectedStepFilter = null),
      ),
      for (final OskCompetitorScenario s in widget.scenarios)
        _FilterChipButton(
          key: Key('comparison_filter_${s.stepNumber}'),
          label: '${s.stepNumber}. ${s.contextTag}',
          selected: _selectedStepFilter == s.stepNumber,
          reduceMotion: reduceMotion,
          onTap: () => setState(() => _selectedStepFilter = s.stepNumber),
        ),
    ];

    return Container(
      width: double.infinity,
      color: colors.card,
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 14 : 20,
        vertical: isCompact ? 8 : 12,
      ),
      child: isCompact
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  for (int i = 0; i < chips.length; i++) ...<Widget>[
                    chips[i],
                    if (i < chips.length - 1) const SizedBox(width: 8),
                  ],
                ],
              ),
            )
          : Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: chips,
            ),
    );
  }

  Widget _buildFooter(AppColorExtension colors, bool isCompact) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 24,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        border: Border(top: BorderSide(color: colors.border)),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.tips_and_updates_rounded, size: 18, color: colors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Wskazówka: Każdy przycisk „▶ Pokaż tę funkcję na żywo” przenosi od razu do działającego modułu w aplikacji.',
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton(
            key: const Key('comparison_modal_done_btn'),
            onPressed: _handleClose,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(96, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Zamknij'),
          ),
        ],
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    super.key,
    required this.label,
    required this.selected,
    required this.reduceMotion,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? colors.primary : colors.surfaceElevated,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? colors.primary : colors.border,
            ),
          ),
          child: Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              color: selected ? Colors.white : colors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ScenarioComparisonCard extends StatelessWidget {
  const _ScenarioComparisonCard({
    required this.scenario,
    required this.isCompact,
    required this.reduceMotion,
    required this.onShowLive,
  });

  final OskCompetitorScenario scenario;
  final bool isCompact;
  final bool reduceMotion;
  final VoidCallback onShowLive;

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;

    return Container(
      key: Key('comparison_scenario_card_${scenario.id}'),
      padding: EdgeInsets.all(isCompact ? 14 : 18),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildScenarioHeader(colors),
          const SizedBox(height: 14),
          if (isCompact) ...<Widget>[
            _ComparisonSidePanel(
              isOurs: false,
              title: OskCompetitorComparisonCatalog.legacyColumnTitle,
              description: scenario.legacyDescription,
              bullets: scenario.legacyPainPoints,
              reduceMotion: reduceMotion,
            ),
            const SizedBox(height: 12),
            _ComparisonSidePanel(
              isOurs: true,
              title: OskCompetitorComparisonCatalog.ourColumnTitle,
              description: scenario.ourDescription,
              bullets: scenario.ourHighlights,
              reduceMotion: reduceMotion,
            ),
          ] else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: _ComparisonSidePanel(
                      isOurs: false,
                      title: OskCompetitorComparisonCatalog.legacyColumnTitle,
                      description: scenario.legacyDescription,
                      bullets: scenario.legacyPainPoints,
                      reduceMotion: reduceMotion,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _ComparisonSidePanel(
                      isOurs: true,
                      title: OskCompetitorComparisonCatalog.ourColumnTitle,
                      description: scenario.ourDescription,
                      bullets: scenario.ourHighlights,
                      reduceMotion: reduceMotion,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildScenarioHeader(AppColorExtension colors) {
    final Widget titleBlock = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(scenario.icon, size: 20, color: colors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Scenariusz ${scenario.stepNumber} • ${scenario.contextTag}',
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.primary,
                      ),
                    ),
                  ),
                  Text(
                    scenario.liveModuleLabel,
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                scenario.title,
                style: AppTypography.titleMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final Widget liveButton = Semantics(
      button: true,
      label: 'Pokaż tę funkcję na żywo: ${scenario.liveModuleLabel}',
      child: FilledButton(
        key: Key('live_demo_btn_${scenario.id}'),
        onPressed: onShowLive,
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(210, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: const Text('▶ Pokaż tę funkcję na żywo'),
      ),
    );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          titleBlock,
          const SizedBox(height: 12),
          liveButton,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(child: titleBlock),
        const SizedBox(width: 16),
        liveButton,
      ],
    );
  }
}

class _ComparisonSidePanel extends StatelessWidget {
  const _ComparisonSidePanel({
    required this.isOurs,
    required this.title,
    required this.description,
    required this.bullets,
    required this.reduceMotion,
  });

  final bool isOurs;
  final String title;
  final String description;
  final List<String> bullets;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final Color accent = isOurs ? colors.success : colors.error;
    final Color surface = isOurs ? colors.successSurface : colors.errorSurface;

    return AnimatedContainer(
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent.withValues(alpha: isOurs ? 0.55 : 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                isOurs ? Icons.check_circle_rounded : Icons.cancel_rounded,
                size: 18,
                color: accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.labelLarge.copyWith(color: accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          for (final String bullet in bullets) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    isOurs ? Icons.bolt_rounded : Icons.remove_rounded,
                    size: 16,
                    color: accent,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      bullet,
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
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
