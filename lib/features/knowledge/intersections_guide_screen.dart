import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/knowledge/models/intersection_lesson_model.dart';
import 'package:nauka_jazdy/features/knowledge/widgets/intersection_diagram_painter.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Moduł „Wykłady o Skrzyżowaniach i Pierwszeństwie” zawierający 8 interaktywnych
/// schematów drogowych oraz quiz kolejności przejazdu (`1 -> 2 -> 3`).
class IntersectionsGuideScreen extends StatefulWidget {
  final int initialCardIndex;
  @visibleForTesting
  final List<IntersectionLessonCard>? lessonsOverride;

  const IntersectionsGuideScreen({
    super.key,
    this.initialCardIndex = 0,
    this.lessonsOverride,
  });

  @override
  State<IntersectionsGuideScreen> createState() =>
      _IntersectionsGuideScreenState();
}

class _IntersectionsGuideScreenState extends State<IntersectionsGuideScreen> {
  static const String _completedPrefsKey = 'intersections_completed_cards_v1';

  final ScrollController _scrollController = ScrollController();
  late int _currentIndex;
  final Map<int, List<String>> _selectionsByCard = <int, List<String>>{};
  final Set<int> _completedCardIndices = <int>{};
  bool _showHintRule = false;

  List<IntersectionLessonCard> get _lessons =>
      widget.lessonsOverride ?? intersectionLessons;

  IntersectionLessonCard get _currentLesson => _lessons[_currentIndex];

  List<String> get _currentSelection =>
      _selectionsByCard[_currentLesson.index] ?? const <String>[];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialCardIndex.clamp(0, _lessons.length - 1);
    _loadCompletedCards();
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
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadCompletedCards() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> saved =
          prefs.getStringList(_completedPrefsKey) ?? const <String>[];
      if (!mounted) return;
      setState(() {
        for (final raw in saved) {
          final parsed = int.tryParse(raw);
          if (parsed != null) {
            _completedCardIndices.add(parsed);
          }
        }
      });
    } catch (_) {
      // Testy bez zamockowanych preferencji działają bezpiecznie.
    }
  }

  Future<void> _saveCompletedCards() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _completedCardIndices.map((i) => i.toString()).toList()
        ..sort();
      await prefs.setStringList(_completedPrefsKey, list);
    } catch (_) {}
  }

  void _selectCard(int index) {
    if (index < 0 || index >= _lessons.length) return;
    HapticService.selectionClick();
    setState(() {
      _currentIndex = index;
      _showHintRule = false;
    });
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  void _onVehicleTapped(String vehicleId) {
    final lesson = _currentLesson;
    final List<String> current = List<String>.from(_currentSelection);

    // Po ułożeniu wszystkich 3 pozycji nie zmieniamy wyboru aż do kliknięcia „Spróbuj ponownie”.
    if (current.length >= lesson.vehicles.length) {
      return;
    }

    if (current.contains(vehicleId)) {
      HapticService.lightImpact();
      current.remove(vehicleId);
      setState(() {
        _selectionsByCard[lesson.index] = List<String>.unmodifiable(current);
      });
      return;
    }

    current.add(vehicleId);
    final bool isComplete = current.length == lesson.vehicles.length;
    final bool isCorrect =
        isComplete && _isOrderEqual(current, lesson.correctOrder);

    if (isComplete) {
      if (isCorrect) {
        HapticService.mediumImpact();
        _completedCardIndices.add(lesson.index);
        _saveCompletedCards();
      } else {
        HapticService.heavyImpact();
      }
    } else {
      HapticService.selectionClick();
    }

    setState(() {
      _selectionsByCard[lesson.index] = List<String>.unmodifiable(current);
    });
  }

  void _undoLastPick() {
    final current = List<String>.from(_currentSelection);
    if (current.isEmpty) return;
    HapticService.lightImpact();
    current.removeLast();
    setState(() {
      _selectionsByCard[_currentLesson.index] =
          List<String>.unmodifiable(current);
    });
  }

  void _resetSelection() {
    HapticService.lightImpact();
    setState(() {
      _selectionsByCard.remove(_currentLesson.index);
    });
  }

  static bool _isOrderEqual(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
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

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 600.0);

    final lesson = _currentLesson;
    final selection = _currentSelection;
    final bool isComplete = selection.length == lesson.vehicles.length;
    final bool isCorrect =
        isComplete && _isOrderEqual(selection, lesson.correctOrder);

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
              T.t('Skrzyżowania i Pierwszeństwo'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              T.t('8 interaktywnych wykładów WORD'),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                key: const Key('intersections_progress_badge'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _completedCardIndices.length == _lessons.length
                      ? colors.successSurface
                      : colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _completedCardIndices.length == _lessons.length
                        ? colors.success.withValues(alpha: 0.45)
                        : colors.primary.withValues(alpha: 0.30),
                  ),
                ),
                child: Text(
                  '${_completedCardIndices.length} / ${_lessons.length}',
                  style: AppTypography.labelMedium.copyWith(
                    color: _completedCardIndices.length == _lessons.length
                        ? colors.success
                        : colors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: Column(
            children: [
              // Pasek wyboru 8 kart tematycznych
              SizedBox(
                height: 46,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                    horizontal: uiWidth * 0.042,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      for (int idx = 0; idx < _lessons.length; idx++) ...[
                        if (idx > 0) const SizedBox(width: 8),
                        Builder(
                          builder: (context) {
                            final item = _lessons[idx];
                            final bool selected = idx == _currentIndex;
                            final bool completed =
                                _completedCardIndices.contains(item.index);
                            return ChoiceChip(
                              key: Key('intersection_tab_${item.index}'),
                              selected: selected,
                              onSelected: (_) => _selectCard(idx),
                              avatar: completed
                                  ? Icon(
                                      Icons.check_circle_rounded,
                                      size: 16,
                                      color: selected
                                          ? Colors.white
                                          : colors.success,
                                    )
                                  : null,
                              label: Text('${item.index}. ${T.t(item.badgeLabel)}'),
                              showCheckmark: false,
                              selectedColor: colors.primary,
                              backgroundColor: colors.card,
                              side: BorderSide(
                                color: selected
                                    ? colors.primary
                                    : (completed
                                        ? colors.success.withValues(alpha: 0.45)
                                        : colors.border),
                              ),
                              labelStyle: AppTypography.labelMedium.copyWith(
                                color: selected
                                    ? Colors.white
                                    : colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    uiWidth * 0.042,
                    8,
                    uiWidth * 0.042,
                    24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Karta tytułowa i wskazówka do lekcji
                      AppCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.primary
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      T.tf('Karta {current} z {total} • {badge}',
                                          {
                                            'current': lesson.index,
                                            'total': _lessons.length,
                                            'badge': T.t(lesson.badgeLabel),
                                          }),
                                      style: AppTypography.labelSmall.copyWith(
                                        color: colors.primary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () {
                                      setState(() {
                                        _showHintRule = !_showHintRule;
                                      });
                                    },
                                    icon: Icon(
                                      _showHintRule
                                          ? Icons.visibility_off_outlined
                                          : Icons.lightbulb_outline_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      _showHintRule
                                          ? T.t('Ukryj zasadę')
                                          : T.t('Zasada'),
                                    ),
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              T.t(lesson.title),
                              style: AppTypography.titleLarge.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              T.t(lesson.subtitle),
                              style: AppTypography.bodySmall.copyWith(
                                color: colors.textSecondary,
                                height: 1.35,
                              ),
                            ),
                            if (_showHintRule) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: colors.warningSurface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color:
                                        colors.warning.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Text(
                                  T.t(lesson.keyRuleSummary),
                                  style: AppTypography.bodySmall.copyWith(
                                    color: colors.textPrimary,
                                    height: 1.45,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Interaktywny schemat skrzyżowania (Canvas CustomPainter)
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: colors.border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: IntersectionDiagramCanvas(
                          key: ValueKey('intersection_canvas_${lesson.index}'),
                          lesson: lesson,
                          selectedOrder: selection,
                          onVehicleTap: _onVehicleTapped,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Interaktywne pytanie sprawdzające kolejność (1 -> 2 -> 3)
                      AppCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              T.t(
                                'Który pojazd przejedzie jako pierwszy? Kliknij właściwą kolejność (1 -> 2 -> 3)',
                              ),
                              style: AppTypography.titleSmall.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w700,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _OrderSequenceBar(
                              selection: selection,
                              vehicles: lesson.vehicles,
                              isComplete: isComplete,
                              isCorrect: isCorrect,
                              onUndo: (!isComplete && selection.isNotEmpty)
                                  ? _undoLastPick
                                  : null,
                              onReset:
                                  selection.isNotEmpty ? _resetSelection : null,
                            ),
                            const SizedBox(height: 12),
                            for (final vehicle in lesson.vehicles) ...[
                              _VehiclePickButton(
                                key: Key('intersection_vehicle_${vehicle.id}'),
                                vehicle: vehicle,
                                assignedPosition:
                                    selection.indexOf(vehicle.id) + 1,
                                isLocked: isComplete,
                                onTap: () => _onVehicleTapped(vehicle.id),
                              ),
                              const SizedBox(height: 8),
                            ],
                            if (isComplete) ...[
                              const SizedBox(height: 6),
                              _OrderFeedbackBox(
                                isCorrect: isCorrect,
                                selectedOrder: selection,
                                lesson: lesson,
                                onRetry: isCorrect ? null : _resetSelection,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Dolny pasek przełączania kart (Poprzednia / Następna karta)
              Container(
                padding: EdgeInsets.fromLTRB(
                  uiWidth * 0.042,
                  10,
                  uiWidth * 0.042,
                  MediaQuery.of(context).padding.bottom + 12,
                ),
                decoration: BoxDecoration(
                  color: colors.card,
                  border: Border(top: BorderSide(color: colors.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('intersection_prev_button'),
                        onPressed: _currentIndex > 0
                            ? () => _selectCard(_currentIndex - 1)
                            : null,
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: Text(T.t('Poprzednia')),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('intersection_next_button'),
                        onPressed: _currentIndex + 1 < _lessons.length
                            ? () => _selectCard(_currentIndex + 1)
                            : null,
                        icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                        label: Text(
                          _currentIndex + 1 < _lessons.length
                              ? T.tf('Następna ({next}/{total})', {
                                  'next': _currentIndex + 2,
                                  'total': _lessons.length,
                                })
                              : T.t('Ostatnia karta'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderSequenceBar extends StatelessWidget {
  final List<String> selection;
  final List<IntersectionVehicleSpec> vehicles;
  final bool isComplete;
  final bool isCorrect;
  final VoidCallback? onUndo;
  final VoidCallback? onReset;

  const _OrderSequenceBar({
    required this.selection,
    required this.vehicles,
    required this.isComplete,
    required this.isCorrect,
    this.onUndo,
    this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isComplete
              ? (isCorrect ? colors.success : colors.error)
              : colors.border,
        ),
      ),
      child: Row(
        children: [
          for (int i = 0; i < 3; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: colors.textSecondary,
                ),
              ),
            Expanded(
              child: _buildSlotChip(
                colors: colors,
                stepNumber: i + 1,
                vehicleId: i < selection.length ? selection[i] : null,
              ),
            ),
          ],
          if (onUndo != null) ...[
            const SizedBox(width: 4),
            IconButton(
              tooltip: T.t('Cofnij ostatni wybór'),
              visualDensity: VisualDensity.compact,
              onPressed: onUndo,
              icon: Icon(
                Icons.backspace_outlined,
                size: 18,
                color: colors.textSecondary,
              ),
            ),
          ] else if (onReset != null) ...[
            const SizedBox(width: 4),
            IconButton(
              tooltip: T.t('Wyczyść kolejność'),
              visualDensity: VisualDensity.compact,
              onPressed: onReset,
              icon: Icon(
                Icons.refresh_rounded,
                size: 18,
                color: colors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSlotChip({
    required AppColorExtension colors,
    required int stepNumber,
    required String? vehicleId,
  }) {
    Color? accent;
    if (vehicleId != null) {
      for (final v in vehicles) {
        if (v.id == vehicleId) {
          accent = v.color;
          break;
        }
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: accent != null ? accent.withValues(alpha: 0.14) : colors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: accent ?? colors.border,
        ),
      ),
      child: Text(
        vehicleId != null ? '$stepNumber. $vehicleId' : '$stepNumber. —',
        textAlign: TextAlign.center,
        style: AppTypography.labelMedium.copyWith(
          color: accent ?? colors.textSecondary,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _VehiclePickButton extends StatelessWidget {
  final IntersectionVehicleSpec vehicle;
  final int assignedPosition; // 0 jeśli niewybrany, 1..3 jeśli wybrany
  final bool isLocked;
  final VoidCallback onTap;

  const _VehiclePickButton({
    super.key,
    required this.vehicle,
    required this.assignedPosition,
    required this.isLocked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isPicked = assignedPosition > 0;

    return Material(
      color: isPicked
          ? vehicle.color.withValues(alpha: 0.10)
          : colors.surfaceElevated,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: isLocked ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isPicked ? vehicle.color : colors.border,
              width: isPicked ? 1.6 : 1.0,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: vehicle.color,
                child: Text(
                  vehicle.id,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  T.t(vehicle.shortLabel),
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (isPicked)
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: vehicle.color,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$assignedPosition',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                )
              else
                Icon(
                  Icons.touch_app_outlined,
                  size: 18,
                  color: colors.textSecondary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderFeedbackBox extends StatelessWidget {
  final bool isCorrect;
  final List<String> selectedOrder;
  final IntersectionLessonCard lesson;
  final VoidCallback? onRetry;

  const _OrderFeedbackBox({
    required this.isCorrect,
    required this.selectedOrder,
    required this.lesson,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Color accent = isCorrect ? colors.success : colors.error;
    final Color surface = isCorrect ? colors.successSurface : colors.errorSurface;

    return Container(
      key: const Key('intersection_feedback_box'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
                color: accent,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isCorrect
                      ? T.tf('Dobrze! Właściwa kolejność: {order}', {
                          'order': lesson.correctOrder.join(' → '),
                        })
                      : T.tf('Twoja kolejność: {selected}. Poprawna: {correct}', {
                          'selected': selectedOrder.join(' → '),
                          'correct': lesson.correctOrder.join(' → '),
                        }),
                  style: AppTypography.titleSmall.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            T.t(lesson.keyRuleSummary),
            style: AppTypography.bodySmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            T.t(lesson.detailedExplanation),
            style: AppTypography.bodySmall.copyWith(
              color: colors.textPrimary,
              height: 1.48,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                key: const Key('intersection_retry_button'),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: Text(T.t('Spróbuj ponownie')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: accent,
                  side: BorderSide(color: accent.withValues(alpha: 0.5)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
