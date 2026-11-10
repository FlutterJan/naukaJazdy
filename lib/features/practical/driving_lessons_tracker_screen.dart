import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/practical/models/driving_lesson_entry.dart';
import 'package:nauka_jazdy/features/practical/repositories/driving_lessons_repository.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';

enum _LessonTypeFilter {
  all('Wszystkie'),
  course('Kurs podstawowy'),
  extra('Doszkalające');

  final String labelPl;
  const _LessonTypeFilter(this.labelPl);
}

/// Narzędzie „Dziennik Moich Jazd (0 / 30 h)” z licznikiem godzin kursu,
/// jazdami doszkalającymi, tagami manewrów, samooceną 1–5 gwiazdek
/// i lokalnym zapisem JSON w `SharedPreferences`.
class DrivingLessonsTrackerScreen extends StatefulWidget {
  @visibleForTesting
  final DrivingLessonsRepository? repositoryOverride;

  const DrivingLessonsTrackerScreen({
    super.key,
    this.repositoryOverride,
  });

  @override
  State<DrivingLessonsTrackerScreen> createState() =>
      _DrivingLessonsTrackerScreenState();
}

class _DrivingLessonsTrackerScreenState
    extends State<DrivingLessonsTrackerScreen> {
  bool _isLoading = true;
  bool _didStartInit = false;
  _LessonTypeFilter _typeFilter = _LessonTypeFilter.all;
  LicenseCategory? _preferredCategory;

  DrivingLessonsRepository get _repo =>
      widget.repositoryOverride ?? DrivingLessonsRepository.instance;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      final settings =
          ProviderScope.containerOf(context, listen: false).read(appSettingsProvider);
      T.syncFromLanguage(settings.language);
      _preferredCategory = settings.licenseCategory;
    } catch (_) {}

    if (!_didStartInit) {
      _didStartInit = true;
      _initRepo();
    }
  }

  Future<void> _initRepo() async {
    if (_repo.isInitialized) {
      try {
        await _repo.ensureInitialized(defaultCategory: _preferredCategory);
      } catch (_) {}
      if (!mounted) return;
      setState(() => _isLoading = false);
      return;
    }

    try {
      await _repo.ensureInitialized(defaultCategory: _preferredCategory);
    } catch (_) {}
    if (!mounted) return;
    setState(() => _isLoading = false);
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

  Future<void> _showTargetHoursSheet(double currentTarget) async {
    HapticService.selectionClick();
    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 600.0);
    double draftTarget = currentTarget;

    final confirmed = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final colors = ctx.appColors;
        return StatefulBuilder(
          builder: (ctx, setModalState) {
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
                ),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(22, 16, 22, 26),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      T.t('Docelowa liczba godzin kursu'),
                      textAlign: TextAlign.center,
                      style: AppTypography.titleLarge.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      T.t('Wybierz próg godzin odpowiedni dla Twojej kategorii (np. 20 h dla kat. A, 30 h dla kat. B)'),
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final preset in <(double, String)>[
                          (20.0, T.t('20 h (Kat. A/T)')),
                          (30.0, T.t('30 h (Kat. B/C)')),
                          (40.0, T.tf('{hours} h', {'hours': '40'})),
                          (60.0, T.t('60 h (Kat. D)')),
                        ])
                          ChoiceChip(
                            key: Key('target_preset_${preset.$1.round()}'),
                            selected: (draftTarget - preset.$1).abs() < 0.01,
                            label: Text(preset.$2),
                            showCheckmark: false,
                            onSelected: (_) {
                              setModalState(() => draftTarget = preset.$1);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton.filledTonal(
                          onPressed: draftTarget > 5
                              ? () => setModalState(() => draftTarget -= 1)
                              : null,
                          icon: const Icon(Icons.remove_rounded),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            T.tf('{hours} h', {
                              'hours': formatDrivingHours(draftTarget),
                            }),
                            style: AppTypography.headlineSmall.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          onPressed: draftTarget < 120
                              ? () => setModalState(() => draftTarget += 1)
                              : null,
                          icon: const Icon(Icons.add_rounded),
                        ),
                      ],
                    ),
                      const SizedBox(height: 18),
                      SizedBox(
                        height: 48,
                        child: FilledButton(
                          key: const Key('target_save_button'),
                          onPressed: () => Navigator.of(ctx).pop(draftTarget),
                          child: Text(T.t('Zapisz cel')),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (confirmed != null) {
      await _repo.setTargetHours(confirmed);
      if (mounted) setState(() {});
    }
  }

  Future<void> _showLessonEditor({DrivingLessonEntry? existing}) async {
    HapticService.mediumImpact();
    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 600.0);

    final savedEntry = await showModalBottomSheet<DrivingLessonEntry>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LessonEditorSheet(
        uiWidth: uiWidth,
        existing: existing,
      ),
    );

    if (savedEntry != null) {
      await _repo.addOrUpdateEntry(savedEntry);
      if (mounted) setState(() {});
    }
  }

  Future<void> _deleteEntry(DrivingLessonEntry entry) async {
    HapticService.lightImpact();
    await _repo.deleteEntry(entry.id);
    if (mounted) setState(() {});
  }

  static String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d.$m.${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 600.0);

    final summary = _repo.computeSummary();
    final filteredEntries = _repo.entries.where((e) {
      return switch (_typeFilter) {
        _LessonTypeFilter.all => true,
        _LessonTypeFilter.course => !e.isExtraLesson,
        _LessonTypeFilter.extra => e.isExtraLesson,
      };
    }).toList(growable: false);

    final String progressHeader = T.tf('{done} / {target} h wyjeżdżonych', {
      'done': formatDrivingHours(summary.totalHours),
      'target': formatDrivingHours(summary.targetHours),
    });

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
        title: Text(
          T.tf('Dziennik Moich Jazd ({done} / {target} h)', {
            'done': formatDrivingHours(summary.totalHours),
            'target': formatDrivingHours(summary.targetHours),
          }),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.titleMedium.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('lessons_add_button'),
        onPressed: () => _showLessonEditor(),
        icon: const Icon(Icons.add_rounded),
        label: Text(T.t('Dodaj jazdę')),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: colors.primary))
          : Center(
              child: SizedBox(
                width: uiWidth,
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    uiWidth * 0.042,
                    8,
                    uiWidth * 0.042,
                    96,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Wizualny licznik wyjeżdżonych godzin + zmiana celu
                      _ProgressSummaryHeroCard(
                        summary: summary,
                        progressHeader: progressHeader,
                        onEditTarget: () =>
                            _showTargetHoursSheet(summary.targetHours),
                      ),
                      const SizedBox(height: 14),

                      // 2. Rozbicie na 7 przećwiczonych elementów
                      _PracticedElementsSummaryCard(summary: summary),
                      const SizedBox(height: 16),

                      // 3. Filtry i lista wpisów
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (int i = 0;
                                i < _LessonTypeFilter.values.length;
                                i++) ...[
                              if (i > 0) const SizedBox(width: 8),
                              ChoiceChip(
                                key: Key(
                                  'lessons_filter_${_LessonTypeFilter.values[i].name}',
                                ),
                                selected:
                                    _typeFilter == _LessonTypeFilter.values[i],
                                onSelected: (_) {
                                  HapticService.selectionClick();
                                  setState(() => _typeFilter =
                                      _LessonTypeFilter.values[i]);
                                },
                                label: Text(
                                  T.t(_LessonTypeFilter.values[i].labelPl),
                                ),
                                showCheckmark: false,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      if (filteredEntries.isEmpty)
                        AppCard(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            children: [
                              Icon(
                                Icons.directions_car_outlined,
                                size: 42,
                                color: colors.textSecondary,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                T.t('Brak zapisanych jazd w tej kategorii.'),
                                textAlign: TextAlign.center,
                                style: AppTypography.titleSmall.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                T.t('Dodaj pierwszą jazdę z instruktorem, zaznacz przećwiczone manewry i zapisz notatkę po lekcji.'),
                                textAlign: TextAlign.center,
                                style: AppTypography.bodySmall.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                key: const Key('lessons_empty_add_button'),
                                onPressed: () => _showLessonEditor(),
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: Text(T.t('Dodaj pierwszą jazdę')),
                              ),
                            ],
                          ),
                        )
                      else
                        for (final entry in filteredEntries) ...[
                          _LessonEntryCard(
                            key: Key('lesson_card_${entry.id}'),
                            entry: entry,
                            formattedDate: _formatDate(entry.date),
                            onTap: () => _showLessonEditor(existing: entry),
                            onDelete: () => _deleteEntry(entry),
                          ),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _ProgressSummaryHeroCard extends StatelessWidget {
  final DrivingLessonsSummary summary;
  final String progressHeader;
  final VoidCallback onEditTarget;

  const _ProgressSummaryHeroCard({
    required this.summary,
    required this.progressHeader,
    required this.onEditTarget,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final int pct = (summary.progressRatio * 100).round();

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          CircularPercentIndicator(
            radius: 42,
            lineWidth: 9,
            percent: summary.progressRatio,
            circularStrokeCap: CircularStrokeCap.round,
            progressColor:
                summary.progressRatio >= 1.0 ? colors.success : colors.primary,
            backgroundColor: colors.surfaceElevated,
            center: Text(
              '$pct%',
              style: AppTypography.titleSmall.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  progressHeader,
                  key: const Key('lessons_counter_text'),
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _MiniMetricChip(
                      label: T.tf('Jazdy: {count}', {
                        'count': summary.lessonsCount,
                      }),
                      color: colors.primary,
                    ),
                    if (summary.extraHours > 0)
                      _MiniMetricChip(
                        label: T.tf('Doszkalające: +{hours} h', {
                          'hours': formatDrivingHours(summary.extraHours),
                        }),
                        color: colors.warning,
                      ),
                    if (summary.lessonsCount > 0)
                      _MiniMetricChip(
                        label: T.tf('Śr. {avg} ★', {
                          'avg': summary.averageRating.toStringAsFixed(1),
                        }),
                        color: colors.proGold,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('lessons_target_button'),
                  onPressed: onEditTarget,
                  icon: const Icon(Icons.flag_outlined, size: 16),
                  label: Text(
                    T.tf('Zmień cel ({target} h)', {
                      'target': formatDrivingHours(summary.targetHours),
                    }),
                  ),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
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

class _MiniMetricChip extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniMetricChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PracticedElementsSummaryCard extends StatelessWidget {
  final DrivingLessonsSummary summary;

  const _PracticedElementsSummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            T.t('Przećwiczone elementy kursu:'),
            style: AppTypography.labelLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final tag in drivingPracticeTags)
                Builder(
                  builder: (context) {
                    final int count = summary.practicedTagCounts[tag] ?? 0;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: count > 0
                            ? colors.successSurface
                            : colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: count > 0
                              ? colors.success.withValues(alpha: 0.4)
                              : colors.border,
                        ),
                      ),
                      child: Text(
                        '${T.t(tag)} • ${count}x',
                        style: AppTypography.labelSmall.copyWith(
                          color: count > 0
                              ? colors.success
                              : colors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LessonEntryCard extends StatelessWidget {
  final DrivingLessonEntry entry;
  final String formattedDate;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _LessonEntryCard({
    super.key,
    required this.entry,
    required this.formattedDate,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  T.tf('{hours} h', {
                    'hours': formatDrivingHours(entry.durationHours),
                  }),
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formattedDate,
                style: AppTypography.labelMedium.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (entry.isExtraLesson) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: colors.warningSurface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    T.t('Doszkalająca'),
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int i = 1; i <= 5; i++)
                    Icon(
                      i <= entry.rating
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      size: 16,
                      color: i <= entry.rating
                          ? colors.proGold
                          : colors.textSecondary.withValues(alpha: 0.4),
                    ),
                ],
              ),
              IconButton(
                key: Key('lesson_delete_${entry.id}'),
                visualDensity: VisualDensity.compact,
                onPressed: onDelete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 19,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          if (entry.instructorName.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              T.tf('Instruktor: {name}', {'name': entry.instructorName}),
              style: AppTypography.bodySmall.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (entry.practicedTags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 5,
              children: [
                for (final tag in entry.practicedTags)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: colors.border),
                    ),
                    child: Text(
                      T.t(tag),
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (entry.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                entry.note,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textPrimary,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LessonEditorSheet extends StatefulWidget {
  const _LessonEditorSheet({
    required this.uiWidth,
    this.existing,
  });

  final double uiWidth;
  final DrivingLessonEntry? existing;

  @override
  State<_LessonEditorSheet> createState() => _LessonEditorSheetState();
}

class _LessonEditorSheetState extends State<_LessonEditorSheet> {
  late final TextEditingController _instructorCtrl;
  late final TextEditingController _noteCtrl;
  late DateTime _draftDate;
  late double _draftDuration;
  late int _draftRating;
  late bool _draftExtra;
  late final Set<String> _draftTags;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _instructorCtrl = TextEditingController(
      text: existing?.instructorName ?? '',
    );
    _noteCtrl = TextEditingController(text: existing?.note ?? '');
    _draftDate = existing?.date ?? DateTime.now();
    _draftDuration = existing?.durationHours ?? 2.0;
    _draftRating = existing?.rating ?? 5;
    _draftExtra = existing?.isExtraLesson ?? false;
    _draftTags = Set<String>.from(existing?.practicedTags ?? const <String>[]);
  }

  @override
  void dispose() {
    _instructorCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _draftDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() => _draftDate = picked);
    }
  }

  void _submit() {
    final id = widget.existing?.id ??
        'lesson_${DateTime.now().microsecondsSinceEpoch}';
    final entry = DrivingLessonEntry(
      id: id,
      date: _draftDate,
      durationHours: _draftDuration,
      instructorName: _instructorCtrl.text.trim(),
      practicedTags: List<String>.unmodifiable(
        drivingPracticeTags.where(_draftTags.contains),
      ),
      note: _noteCtrl.text.trim(),
      rating: _draftRating,
      isExtraLesson: _draftExtra,
    );
    Navigator.of(context).pop(entry);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        width: widget.uiWidth,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 14, 20, 24 + bottomInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                widget.existing == null
                    ? T.t('Nowy wpis z jazdy')
                    : T.t('Edytuj wpis z jazdy'),
                style: AppTypography.titleLarge.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),

              // Typ jazdy + data
              Row(
                children: [
                  FilterChip(
                    key: const Key('lesson_extra_chip'),
                    selected: _draftExtra,
                    label: Text(T.t('Jazda doszkalająca')),
                    onSelected: (v) => setState(() => _draftExtra = v),
                  ),
                  const Spacer(),
                  OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(
                      Icons.calendar_today_rounded,
                      size: 16,
                    ),
                    label: Text(
                      _DrivingLessonsTrackerScreenState._formatDate(_draftDate),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Czas trwania
              Text(
                T.tf('Czas trwania ({hours} h)', {
                  'hours': formatDrivingHours(_draftDuration),
                }),
                style: AppTypography.labelLarge.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final d in const [1.0, 1.5, 2.0, 2.5, 3.0])
                    ChoiceChip(
                      key: Key('lesson_duration_$d'),
                      selected: (_draftDuration - d).abs() < 0.01,
                      label: Text(
                        T.tf('{hours} h', {'hours': formatDrivingHours(d)}),
                      ),
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _draftDuration = d),
                    ),
                ],
              ),
              const SizedBox(height: 14),

              // Imię instruktora
              TextField(
                key: const Key('lesson_instructor_field'),
                controller: _instructorCtrl,
                decoration: InputDecoration(
                  labelText: T.t('Imię instruktora (opcjonalnie)'),
                  hintText: T.t('Np. Marek'),
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),

              // Przećwiczone elementy (tagi)
              Text(
                T.t('Przećwiczone elementy:'),
                style: AppTypography.labelLarge.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final tag in drivingPracticeTags)
                    FilterChip(
                      key: Key('lesson_tag_$tag'),
                      selected: _draftTags.contains(tag),
                      label: Text(T.t(tag)),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _draftTags.add(tag);
                          } else {
                            _draftTags.remove(tag);
                          }
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 14),

              // Samoocena 1-5 gwiazdek
              Text(
                T.tf('Samoocena jazdy ({rating} / 5 ★)', {
                  'rating': _draftRating,
                }),
                style: AppTypography.labelLarge.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  for (int star = 1; star <= 5; star++)
                    IconButton(
                      key: Key('lesson_star_$star'),
                      onPressed: () => setState(() => _draftRating = star),
                      icon: Icon(
                        star <= _draftRating
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: star <= _draftRating
                            ? colors.proGold
                            : colors.textSecondary,
                        size: 32,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),

              // Notatka własna
              TextField(
                key: const Key('lesson_note_field'),
                controller: _noteCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: T.t('Notatka własna'),
                  hintText: T.t(
                    'Np. Pamiętać o redukcji do 2 przed rondem przy WORD',
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),

              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  key: const Key('lesson_save_button'),
                  onPressed: _submit,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(T.t('Zapisz jazdę')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
