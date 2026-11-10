import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/knowledge/models/dashboard_light_model.dart';
import 'package:nauka_jazdy/features/knowledge/widgets/dashboard_light_icon.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Interaktywny katalog „Kontrolki na Desce Rozdzielczej” podzielony na 3 grupy
/// kolorystyczne (Czerwone, Żółte/Pomarańczowe, Zielone/Niebieskie) zgodnie z
/// wymaganiami egzaminu na placu manewrowym i testów WORD.
class DashboardLightsScreen extends StatefulWidget {
  final DashboardLightGroup? initialGroupFilter;

  const DashboardLightsScreen({
    super.key,
    this.initialGroupFilter,
  });

  @override
  State<DashboardLightsScreen> createState() => _DashboardLightsScreenState();
}

class _DashboardLightsScreenState extends State<DashboardLightsScreen> {
  final TextEditingController _searchController = TextEditingController();
  DashboardLightGroup? _groupFilter;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _groupFilter = widget.initialGroupFilter;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      final settings =
          ProviderScope.containerOf(context, listen: false).read(appSettingsProvider);
      T.syncFromLanguage(settings.language);
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleBack() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      router?.go('/knowledge');
    }
  }

  void _showLightDetailsModal(
    BuildContext context,
    DashboardLightItem item,
    double uiWidth,
  ) {
    HapticService.lightImpact();
    final colors = context.appColors;

    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: uiWidth,
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.85,
            ),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(28),
                topRight: Radius.circular(28),
              ),
              border: Border(top: BorderSide(color: colors.border)),
            ),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 18),
                      decoration: BoxDecoration(
                        color: colors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Center(
                    child: DashboardLightIcon(
                      item: item,
                      size: 88,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: item.iconColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: item.iconColor.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        T.t(item.group.badgeText),
                        style: AppTypography.labelMedium.copyWith(
                          color: item.iconColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    T.t(item.name),
                    textAlign: TextAlign.center,
                    style: AppTypography.headlineSmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _SheetInfoBox(
                    icon: Icons.info_outline_rounded,
                    title: T.t('Co oznacza?'),
                    body: T.t(item.meaning),
                    accent: colors.primary,
                    background: colors.surfaceElevated,
                  ),
                  const SizedBox(height: 12),
                  _SheetInfoBox(
                    icon: item.group == DashboardLightGroup.red
                        ? Icons.pan_tool_rounded
                        : Icons.directions_car_rounded,
                    title: T.t('Co należy zrobić podczas jazdy?'),
                    body: T.t(item.whatToDo),
                    accent: item.iconColor,
                    background: item.iconColor.withValues(alpha: 0.10),
                  ),
                  const SizedBox(height: 12),
                  _SheetInfoBox(
                    icon: Icons.school_rounded,
                    title: T.t('Wskazówka na egzamin WORD'),
                    body: T.t(item.wordExamTip),
                    accent: colors.warning,
                    background: colors.warningSurface,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 600.0);

    final filtered = filterDashboardLights(
      groupFilter: _groupFilter,
      query: _searchQuery,
    );

    final List<DashboardLightGroup> visibleGroups = DashboardLightGroup.values
        .where((g) => filtered.any((item) => item.group == g))
        .toList(growable: false);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leadingWidth: 60,
        leading: Center(
          child: Material(
            color: colors.surfaceElevated,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: colors.border),
            ),
            child: InkWell(
              onTap: _handleBack,
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 40,
                height: 40,
                child: Padding(
                  padding: const EdgeInsets.only(left: 5),
                  child: Icon(
                    Icons.arrow_back_ios,
                    size: 18,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              T.t('Kontrolki na Desce Rozdzielczej'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              T.t('Kolory, znaczenie i reakcja kierowcy'),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: Column(
            children: [
              // Wyszukiwarka kontrolek + filtry 3 grup kolorystycznych
              Padding(
                padding: EdgeInsets.fromLTRB(
                  uiWidth * 0.042,
                  6,
                  uiWidth * 0.042,
                  8,
                ),
                child: TextField(
                  key: const Key('dashboard_lights_search_field'),
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: T.t(
                      'Szukaj kontrolki (np. olej, ABS, Check Engine)...',
                    ),
                    hintStyle: AppTypography.bodyMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                    prefixIcon: Icon(
                      CupertinoIcons.search,
                      size: 18,
                      color: colors.textSecondary,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              Icons.clear_rounded,
                              size: 18,
                              color: colors.textSecondary,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: colors.card,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: colors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: colors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: colors.primary, width: 1.5),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 44,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                    horizontal: uiWidth * 0.042,
                    vertical: 2,
                  ),
                  child: Row(
                    children: [
                      _GroupFilterChip(
                        chipKey: const Key('lights_group_all'),
                        label: '${T.t('Wszystkie')} (${wordDashboardLights.length})',
                        selected: _groupFilter == null,
                        accent: colors.primary,
                        onTap: () {
                          HapticService.selectionClick();
                          setState(() => _groupFilter = null);
                        },
                      ),
                      const SizedBox(width: 8),
                      _GroupFilterChip(
                        chipKey: const Key('lights_group_red'),
                        label: T.t('Czerwone (6)'),
                        selected: _groupFilter == DashboardLightGroup.red,
                        accent: DashboardLightGroup.red.color,
                        onTap: () {
                          HapticService.selectionClick();
                          setState(() => _groupFilter = DashboardLightGroup.red);
                        },
                      ),
                      const SizedBox(width: 8),
                      _GroupFilterChip(
                        chipKey: const Key('lights_group_yellowAmber'),
                        label: T.t('Żółte / Pomar. (7)'),
                        selected:
                            _groupFilter == DashboardLightGroup.yellowAmber,
                        accent: DashboardLightGroup.yellowAmber.color,
                        onTap: () {
                          HapticService.selectionClick();
                          setState(() =>
                              _groupFilter = DashboardLightGroup.yellowAmber);
                        },
                      ),
                      const SizedBox(width: 8),
                      _GroupFilterChip(
                        chipKey: const Key('lights_group_greenBlue'),
                        label: T.t('Zielone i Nieb. (5)'),
                        selected: _groupFilter == DashboardLightGroup.greenBlue,
                        accent: DashboardLightGroup.greenBlue.color,
                        onTap: () {
                          HapticService.selectionClick();
                          setState(() =>
                              _groupFilter = DashboardLightGroup.greenBlue);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          T.t('Brak kontrolek pasujących do wyszukiwania.'),
                          style: AppTypography.bodyMedium.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          uiWidth * 0.042,
                          8,
                          uiWidth * 0.042,
                          32,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_searchQuery.trim().isEmpty &&
                                _groupFilter == null) ...[
                              _ColorCodeOverviewCard(),
                              const SizedBox(height: 16),
                            ],
                            for (final group in visibleGroups) ...[
                              _GroupSectionHeader(group: group),
                              const SizedBox(height: 8),
                              for (final item in filtered
                                  .where((e) => e.group == group)) ...[
                                _DashboardLightTile(
                                  key: Key('dashboard_light_${item.id}'),
                                  item: item,
                                  onTap: () => _showLightDetailsModal(
                                    context,
                                    item,
                                    uiWidth,
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                              const SizedBox(height: 12),
                            ],
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorCodeOverviewCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFF0E131B),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Image.asset('assets/kontrolki.png', fit: BoxFit.contain),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  T.t('Zasada kolorów w aucie WORD:'),
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  T.t(
                    'Czerwona = STOP (zakaz jazdy) • Żółta = awaria / uwaga • Zielona / Niebieska = światła aktywne.',
                  ),
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.35,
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

class _GroupFilterChip extends StatelessWidget {
  final Key chipKey;
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _GroupFilterChip({
    required this.chipKey,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ChoiceChip(
      key: chipKey,
      selected: selected,
      onSelected: (_) => onTap(),
      label: Text(label),
      showCheckmark: false,
      selectedColor: accent,
      backgroundColor: colors.card,
      side: BorderSide(color: selected ? accent : colors.border),
      labelStyle: AppTypography.labelSmall.copyWith(
        color: selected ? Colors.white : colors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _GroupSectionHeader extends StatelessWidget {
  final DashboardLightGroup group;

  const _GroupSectionHeader({required this.group});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: group.color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: group.color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: group.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  T.t(group.title),
                  style: AppTypography.titleSmall.copyWith(
                    color: group.color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  T.t(group.subtitle),
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w500,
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

class _DashboardLightTile extends StatelessWidget {
  final DashboardLightItem item;
  final VoidCallback onTap;

  const _DashboardLightTile({
    super.key,
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          DashboardLightIcon(item: item, size: 54),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  T.t(item.name),
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  T.t(item.shortMeaning),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.chevron_right_rounded, color: colors.textSecondary),
        ],
      ),
    );
  }
}

class _SheetInfoBox extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final Color accent;
  final Color background;

  const _SheetInfoBox({
    required this.icon,
    required this.title,
    required this.body,
    required this.accent,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 8),
              Text(
                title,
                style: AppTypography.labelLarge.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textPrimary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

