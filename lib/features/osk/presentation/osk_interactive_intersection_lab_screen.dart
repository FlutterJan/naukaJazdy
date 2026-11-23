import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/ai_instructor/ai_instructor_sheet.dart';
import 'package:nauka_jazdy/features/osk/data/osk_intersection_lab_catalog.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _kLabPassedScenariosPrefsKey = 'osk_intersection_lab_passed_ids_v1';

enum _LabSimulationOutcome {
  idle,
  running,
  passed,
  collision,
}

/// Interaktywne Laboratorium 30 Skrzyżowań Egzaminacyjnych WORD 2D.
///
/// Kursant klika bezpośrednio na pojazdy (`A`, `B`, `C`, `D`) w kolejności
/// przejazdu `1 → 2 → 3 → 4`, a następnie uruchamia symulację ruchu 2D.
class OskInteractiveIntersectionLabScreen extends ConsumerStatefulWidget {
  final int initialScenarioIndex;

  const OskInteractiveIntersectionLabScreen({
    super.key,
    this.initialScenarioIndex = 0,
  });

  @override
  ConsumerState<OskInteractiveIntersectionLabScreen> createState() =>
      _OskInteractiveIntersectionLabScreenState();
}

class _OskInteractiveIntersectionLabScreenState
    extends ConsumerState<OskInteractiveIntersectionLabScreen>
    with SingleTickerProviderStateMixin {
  late int _currentIndex;
  final List<String> _selectedOrder = <String>[];
  final Set<String> _passedScenarioIds = <String>{};

  late final AnimationController _animController;
  _LabSimulationOutcome _outcome = _LabSimulationOutcome.idle;
  String? _collisionVehicleA;
  String? _collisionVehicleB;
  String? _collisionMessage;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialScenarioIndex.clamp(
      0,
      OskIntersectionLabCatalog.scenarios.length - 1,
    );
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..addStatusListener(_onAnimationStatus);
    _loadPassedScenarios();
  }

  @override
  void dispose() {
    _animController.removeStatusListener(_onAnimationStatus);
    _animController.dispose();
    super.dispose();
  }

  LabIntersectionScenario get _scenario =>
      OskIntersectionLabCatalog.scenarios[_currentIndex];

  Future<void> _loadPassedScenarios() async {
    final SharedPreferences? prefs = ref.read(sharedPreferencesProvider);
    if (prefs == null) return;
    final List<String>? saved = prefs.getStringList(_kLabPassedScenariosPrefsKey);
    if (saved != null && mounted) {
      setState(() {
        _passedScenarioIds.addAll(saved);
      });
    }
  }

  Future<void> _persistPassedScenario(String id) async {
    final SharedPreferences? prefs = ref.read(sharedPreferencesProvider);
    if (prefs == null) return;
    await prefs.setStringList(
      _kLabPassedScenariosPrefsKey,
      _passedScenarioIds.toList(growable: false),
    );
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() {
        if (_collisionVehicleA != null) {
          _outcome = _LabSimulationOutcome.collision;
        } else {
          _outcome = _LabSimulationOutcome.passed;
          _passedScenarioIds.add(_scenario.id);
          _persistPassedScenario(_scenario.id);
        }
      });
    }
  }

  void _selectScenario(int index) {
    final int clamped = index.clamp(
      0,
      OskIntersectionLabCatalog.scenarios.length - 1,
    );
    HapticService.selectionClick();
    _animController.stop();
    _animController.value = 0.0;
    setState(() {
      _currentIndex = clamped;
      _selectedOrder.clear();
      _outcome = _LabSimulationOutcome.idle;
      _collisionVehicleA = null;
      _collisionVehicleB = null;
      _collisionMessage = null;
    });
  }

  void _selectDifficulty(IntersectionLabDifficulty difficulty) {
    final int firstIdx = OskIntersectionLabCatalog.scenarios.indexWhere(
      (s) => s.difficulty == difficulty,
    );
    if (firstIdx >= 0) {
      _selectScenario(firstIdx);
    }
  }

  void _onTapVehicle(String vehicleId) {
    if (_outcome == _LabSimulationOutcome.running) return;
    HapticService.selectionClick();
    setState(() {
      if (_outcome != _LabSimulationOutcome.idle) {
        _animController.value = 0.0;
        _outcome = _LabSimulationOutcome.idle;
        _collisionVehicleA = null;
        _collisionVehicleB = null;
        _collisionMessage = null;
      }
      if (_selectedOrder.contains(vehicleId)) {
        _selectedOrder.remove(vehicleId);
      } else if (_selectedOrder.length < _scenario.vehicles.length) {
        _selectedOrder.add(vehicleId);
      }
    });
  }

  void _clearSelection() {
    HapticService.selectionClick();
    _animController.stop();
    _animController.value = 0.0;
    setState(() {
      _selectedOrder.clear();
      _outcome = _LabSimulationOutcome.idle;
      _collisionVehicleA = null;
      _collisionVehicleB = null;
      _collisionMessage = null;
    });
  }

  void _runSimulation() {
    if (_selectedOrder.length != _scenario.vehicles.length) return;
    HapticService.lightImpact();

    final List<String> expected = _scenario.expectedOrderIds;
    int mismatchIndex = -1;
    for (int i = 0; i < expected.length; i++) {
      if (_selectedOrder[i] != expected[i]) {
        mismatchIndex = i;
        break;
      }
    }

    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    if (mismatchIndex == -1) {
      // Poprawna kolejność!
      setState(() {
        _collisionVehicleA = null;
        _collisionVehicleB = null;
        _collisionMessage = null;
        _outcome = reduceMotion
            ? _LabSimulationOutcome.passed
            : _LabSimulationOutcome.running;
      });
      if (reduceMotion) {
        _animController.value = 1.0;
        _passedScenarioIds.add(_scenario.id);
        _persistPassedScenario(_scenario.id);
        HapticService.mediumImpact();
      } else {
        _animController.duration = const Duration(milliseconds: 2200);
        _animController.forward(from: 0.0);
      }
    } else {
      // Błędna kolejność — wyznacz pierwszą kolizję / wymuszenie
      final String wrongChosenId = _selectedOrder[mismatchIndex];
      final String rightExpectedId = expected[mismatchIndex];
      final LabVehicle wrongV =
          _scenario.vehicles.firstWhere((v) => v.id == wrongChosenId);
      final LabVehicle rightV =
          _scenario.vehicles.firstWhere((v) => v.id == rightExpectedId);

      setState(() {
        _collisionVehicleA = wrongChosenId;
        _collisionVehicleB = rightExpectedId;
        _collisionMessage =
            'Wymuszenie pierwszeństwa na pozycji ${mismatchIndex + 1}! '
            'Pojazd $wrongChosenId (${wrongV.type.labelPl}) musi ustąpić pojazdowi '
            '$rightExpectedId (${rightV.type.labelPl}).';
        _outcome = reduceMotion
            ? _LabSimulationOutcome.collision
            : _LabSimulationOutcome.running;
      });
      if (reduceMotion) {
        _animController.value = 1.0;
        HapticService.heavyImpact();
      } else {
        _animController.duration = const Duration(milliseconds: 1100);
        _animController.forward(from: 0.0);
      }
    }
  }

  void _openAiInstructor() {
    final String userOrderStr =
        _selectedOrder.isEmpty ? 'brak wyboru' : _selectedOrder.join(' → ');
    final String expectedStr = _scenario.expectedOrderIds.join(' → ');
    final List<String> signCodes = _scenario.controls
        .expand((c) => c.signCodes)
        .toSet()
        .toList(growable: false);

    final String promptQuestion =
        'Skrzyżowanie #${_scenario.number}: ${_scenario.title}. '
        'Znaki: ${signCodes.isEmpty ? 'brak (równorzędne / sygnalizacja)' : signCodes.join(', ')}. '
        'Uczestnicy: ${_scenario.vehicles.map((v) => '${v.id}: ${v.roleHint}').join('; ')}. '
        'Jaka jest prawidłowa kolejność przejazdu?';

    showAiInstructorSheet(
      context,
      questionContext: AiQuestionContext(
        questionId: 51000 + _scenario.number,
        questionText: promptQuestion,
        isYesNo: false,
        answerOptions: <String>[expectedStr],
        correctAnswer: expectedStr,
        userAnswer: userOrderStr,
        points: 3,
        thematicCategory: _scenario.difficulty.title,
        explanationPl:
            '${_scenario.legalExplanation} (Podstawa: ${_scenario.legalBasis})',
      ),
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final LogicalKeyboardKey key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowLeft && _currentIndex > 0) {
      _selectScenario(_currentIndex - 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight &&
        _currentIndex < OskIntersectionLabCatalog.scenarios.length - 1) {
      _selectScenario(_currentIndex + 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.backspace && _selectedOrder.isNotEmpty) {
      setState(() {
        _selectedOrder.removeLast();
        _outcome = _LabSimulationOutcome.idle;
      });
      return KeyEventResult.handled;
    }
    if ((key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) &&
        _selectedOrder.length == _scenario.vehicles.length) {
      _runSimulation();
      return KeyEventResult.handled;
    }

    String? vehicleLetter;
    if (key == LogicalKeyboardKey.keyA || key == LogicalKeyboardKey.digit1) {
      vehicleLetter = 'A';
    } else if (key == LogicalKeyboardKey.keyB ||
        key == LogicalKeyboardKey.digit2) {
      vehicleLetter = 'B';
    } else if (key == LogicalKeyboardKey.keyC ||
        key == LogicalKeyboardKey.digit3) {
      vehicleLetter = 'C';
    } else if (key == LogicalKeyboardKey.keyD ||
        key == LogicalKeyboardKey.digit4) {
      vehicleLetter = 'D';
    }

    if (vehicleLetter != null &&
        _scenario.vehicles.any((v) => v.id == vehicleLetter)) {
      _onTapVehicle(vehicleLetter);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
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
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024;
    final int passedCount = _passedScenarioIds.length;
    final int totalCount = OskIntersectionLabCatalog.scenarios.length;

    return Focus(
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.card,
          foregroundColor: colors.textPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: Border(bottom: BorderSide(color: colors.border)),
          automaticallyImplyLeading: false,
          leadingWidth: 60,
          leading: AppBackButton(onPressed: _handleBack),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Laboratorium 30 Skrzyżowań WORD',
                style: AppTypography.titleMedium.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Zaliczono: $passedCount / $totalCount scenariuszy • Klawisze A–D, Enter',
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          actions: <Widget>[
            Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: passedCount == totalCount
                    ? colors.successSurface
                    : (isDark
                        ? colors.primary.withValues(alpha: 0.16)
                        : AppColors.primaryContainerLight),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: passedCount == totalCount
                      ? colors.success
                      : colors.primary.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                '$passedCount/$totalCount',
                style: AppTypography.labelLarge.copyWith(
                  color:
                      passedCount == totalCount ? colors.success : colors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: isDesktop
              ? _buildDesktopLayout(context)
              : _buildMobileLayout(context),
        ),
      ),
    );
  }

  Widget _buildDesktopLayout(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            flex: 12,
            child: Column(
              children: <Widget>[
                _buildDifficultyBar(context),
                const SizedBox(height: 12),
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: _buildIntersectionCanvas(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 10,
            child: SingleChildScrollView(
              child: _buildControlPanel(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildDifficultyBar(context),
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: 1.0,
            child: _buildIntersectionCanvas(context),
          ),
          const SizedBox(height: 12),
          _buildControlPanel(context),
        ],
      ),
    );
  }

  Widget _buildDifficultyBar(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: IntersectionLabDifficulty.values.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int index) {
          final IntersectionLabDifficulty diff =
              IntersectionLabDifficulty.values[index];
          final bool active = _scenario.difficulty == diff;
          return Semantics(
            button: true,
            selected: active,
            label: diff.title,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: Key('lab_level_${diff.level}'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => _selectDifficulty(diff),
                child: AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 160),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: active ? colors.primary : colors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: active ? colors.primary : colors.border,
                    ),
                    boxShadow:
                        !active && !isDark ? AppColors.lightCardShadows : null,
                  ),
                  child: Center(
                    child: Text(
                      diff.shortTitle,
                      style: AppTypography.labelMedium.copyWith(
                        color: active ? Colors.white : colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildIntersectionCanvas(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isPassed = _passedScenarioIds.contains(_scenario.id);

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _outcome == _LabSimulationOutcome.collision
              ? colors.error
              : isPassed
                  ? colors.success
                  : colors.border,
          width: 2,
        ),
        boxShadow: isDark ? null : AppColors.lightCardShadows,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double size = math.min(
              constraints.maxWidth,
              constraints.maxHeight,
            );
            return AnimatedBuilder(
              animation: _animController,
              builder: (BuildContext context, _) {
                return Stack(
                  children: <Widget>[
                    CustomPaint(
                      size: Size(size, size),
                      painter: _IntersectionLabPainter(
                        scenario: _scenario,
                        selectedOrder: _selectedOrder,
                        progress: _animController.value,
                        outcome: _outcome,
                        collisionVehicleA: _collisionVehicleA,
                        collisionVehicleB: _collisionVehicleB,
                      ),
                    ),
                    // Interaktywne strefy kliknięcia (min. 48x48) nad każdym pojazdem
                    if (_outcome != _LabSimulationOutcome.running)
                      ..._scenario.vehicles.map((LabVehicle v) {
                        final Offset pos = v.startPosition;
                        const double hitSize = 56.0;
                        final double left = (pos.dx * size - hitSize / 2)
                            .clamp(0.0, math.max(0.0, size - hitSize));
                        final double top = (pos.dy * size - hitSize / 2)
                            .clamp(0.0, math.max(0.0, size - hitSize));
                        final int orderIdx = _selectedOrder.indexOf(v.id);
                        return Positioned(
                          left: left,
                          top: top,
                          width: hitSize,
                          height: hitSize,
                          child: Semantics(
                            button: true,
                            label:
                                'Pojazd ${v.id}, ${v.type.labelPl}, ${v.roleHint}'
                                '${orderIdx >= 0 ? ', wybrany jako numer ${orderIdx + 1}' : ''}',
                            child: Tooltip(
                              message:
                                  'Pojazd ${v.id}: ${v.type.labelPl}\n${v.roleHint}',
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  key: Key('lab_vehicle_${v.id}'),
                                  customBorder: const CircleBorder(),
                                  onTap: () => _onTapVehicle(v.id),
                                  child: const SizedBox.expand(),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    // Odznaka statusu w rogu planszy
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.card.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: colors.border),
                          boxShadow:
                              isDark ? null : AppColors.lightCardShadows,
                        ),
                        child: Text(
                          '#${_scenario.number} • ${_scenario.shortTrapTag}',
                          style: AppTypography.labelSmall.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    if (isPassed)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          key: const Key('lab_passed_badge'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: colors.success,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                Icons.check_circle_rounded,
                                color: Colors.white,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Zaliczony',
                                style: AppTypography.labelSmall.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildControlPanel(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final List<String> uniqueSigns = _scenario.controls
        .expand((c) => c.signCodes)
        .toSet()
        .toList(growable: false);
    final bool readyToCheck =
        _selectedOrder.length == _scenario.vehicles.length &&
            _outcome != _LabSimulationOutcome.running;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Karta scenariusza + nawigacja 1..30
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.border),
            boxShadow: isDark ? null : AppColors.lightCardShadows,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Scenariusz ${_scenario.number} z ${OskIntersectionLabCatalog.scenarios.length}',
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('lab_prev_scenario'),
                    tooltip: 'Poprzedni scenariusz',
                    onPressed: _currentIndex > 0
                        ? () => _selectScenario(_currentIndex - 1)
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  IconButton(
                    key: const Key('lab_next_scenario'),
                    tooltip: 'Następny scenariusz',
                    onPressed: _currentIndex <
                            OskIntersectionLabCatalog.scenarios.length - 1
                        ? () => _selectScenario(_currentIndex + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              Text(
                _scenario.title,
                style: AppTypography.titleMedium.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (uniqueSigns.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: uniqueSigns
                      .map(
                        (code) => RoadSignBadge(
                          code: code,
                          size: 40,
                          showCodeLabel: true,
                          interactiveZoomOnTap: true,
                        ),
                      )
                      .toList(growable: false),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Karta wyboru kolejności (1 -> 2 -> 3 -> 4)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.border),
            boxShadow: isDark ? null : AppColors.lightCardShadows,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Klikaj pojazdy w kolejności przejazdu:',
                      style: AppTypography.titleSmall.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    key: const Key('lab_clear_order'),
                    onPressed:
                        _selectedOrder.isEmpty ? null : _clearSelection,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Wyczyść'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List<Widget>.generate(_scenario.vehicles.length, (i) {
                  final String? chosenId =
                      i < _selectedOrder.length ? _selectedOrder[i] : null;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: chosenId != null
                          ? colors.primary.withValues(alpha: 0.14)
                          : colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color:
                            chosenId != null ? colors.primary : colors.border,
                      ),
                    ),
                    child: Text(
                      chosenId != null ? '${i + 1}. Pojazd $chosenId' : '${i + 1}. ?',
                      style: AppTypography.labelLarge.copyWith(
                        color: chosenId != null
                            ? colors.primary
                            : colors.textSecondary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              // Lista uczestników z możliwością kliknięcia także z panelu (accessibility + keyboard)
              ..._scenario.vehicles.map((LabVehicle v) {
                final int idx = _selectedOrder.indexOf(v.id);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _onTapVehicle(v.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: idx >= 0
                              ? v.color.withValues(alpha: 0.10)
                              : colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: idx >= 0 ? v.color : colors.border,
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: v.color,
                              child: Text(
                                v.id,
                                style: AppTypography.labelMedium.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                v.roleHint,
                                style: AppTypography.bodySmall.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (idx >= 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.primary,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${idx + 1}',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  key: const Key('lab_run_simulation_btn'),
                  onPressed: readyToCheck ? _runSimulation : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: colors.surfaceElevated,
                    disabledForegroundColor: colors.textSecondary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text(
                    '▶ Sprawdź i uruchom ruch na skrzyżowaniu',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Wynik symulacji (Zaliczony lub Kolizja + AI Instruktor)
        if (_outcome == _LabSimulationOutcome.passed ||
            _outcome == _LabSimulationOutcome.collision) ...<Widget>[
          const SizedBox(height: 12),
          _buildOutcomeCard(context),
        ],

        const SizedBox(height: 12),
        _buildScenarioSelectorGrid(context),
      ],
    );
  }

  Widget _buildOutcomeCard(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isSuccess = _outcome == _LabSimulationOutcome.passed;
    final Color accent = isSuccess ? colors.success : colors.error;
    final Color titleColor = isSuccess
        ? (isDark ? colors.success : const Color(0xFF047857))
        : (isDark ? colors.error : AppColors.onErrorContainerLight);

    return Container(
      key: Key(isSuccess ? 'lab_outcome_passed' : 'lab_outcome_collision'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isSuccess ? colors.successSurface : colors.errorSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent, width: 1.5),
        boxShadow: isDark ? null : AppColors.lightCardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                isSuccess
                    ? Icons.verified_rounded
                    : Icons.car_crash_rounded,
                color: titleColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isSuccess
                      ? 'Bezbłędny przejazd! Scenariusz Zaliczony'
                      : 'Kolizja / Wymuszenie pierwszeństwa!',
                  style: AppTypography.titleSmall.copyWith(
                    color: titleColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (!isSuccess && _collisionMessage != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              _collisionMessage!,
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            _scenario.legalExplanation,
            style: AppTypography.bodySmall.copyWith(
              color: colors.textPrimary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Podstawa prawna: ${_scenario.legalBasis}',
            style: AppTypography.labelSmall.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('lab_ask_ai_instructor_btn'),
                  onPressed: _openAiInstructor,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: const Text('✨ Dopytaj AI Instruktora'),
                ),
              ),
              if (isSuccess &&
                  _currentIndex <
                      OskIntersectionLabCatalog.scenarios.length - 1) ...<Widget>[
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  key: const Key('lab_next_after_pass_btn'),
                  onPressed: () => _selectScenario(_currentIndex + 1),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.success,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: const Text('Następne'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScenarioSelectorGrid(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final List<LabIntersectionScenario> levelScenarios =
        OskIntersectionLabCatalog.scenarios
            .where((s) => s.difficulty == _scenario.difficulty)
            .toList(growable: false);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
        boxShadow: isDark ? null : AppColors.lightCardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            _scenario.difficulty.title,
            style: AppTypography.labelLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _scenario.difficulty.description,
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: levelScenarios.map((LabIntersectionScenario s) {
              final int idx = s.number - 1;
              final bool selected = idx == _currentIndex;
              final bool passed = _passedScenarioIds.contains(s.id);
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  key: Key('lab_scenario_chip_${s.number}'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _selectScenario(idx),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? colors.primary
                          : passed
                              ? colors.successSurface
                              : colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected
                            ? colors.primary
                            : passed
                                ? colors.success
                                : colors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (passed) ...<Widget>[
                          Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: selected ? Colors.white : colors.success,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          '#${s.number}',
                          style: AppTypography.labelMedium.copyWith(
                            color: selected ? Colors.white : colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(growable: false),
          ),
        ],
      ),
    );
  }
}

/// Rysuje skrzyżowanie 2D: drogi, rondo, torowisko, znaki, sygnalizatory,
/// policjanta, tory jazdy, animowane pojazdy i punkt kolizji.
class _IntersectionLabPainter extends CustomPainter {
  final LabIntersectionScenario scenario;
  final List<String> selectedOrder;
  final double progress;
  final _LabSimulationOutcome outcome;
  final String? collisionVehicleA;
  final String? collisionVehicleB;

  const _IntersectionLabPainter({
    required this.scenario,
    required this.selectedOrder,
    required this.progress,
    required this.outcome,
    required this.collisionVehicleA,
    required this.collisionVehicleB,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Tło zieleni / pobocza
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFDCFCE7),
    );

    // 2. Asfalt krzyżujących się dróg
    final Paint roadPaint = Paint()..color = const Color(0xFF334155);
    final double roadHalf = w * 0.14;
    canvas.drawRect(
      Rect.fromLTWH(w * 0.5 - roadHalf, 0, roadHalf * 2, h),
      roadPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.5 - roadHalf, w, roadHalf * 2),
      roadPaint,
    );

    // Rondo C-12
    if (scenario.isRoundabout) {
      canvas.drawCircle(
        Offset(w * 0.5, h * 0.5),
        w * 0.25,
        roadPaint,
      );
      canvas.drawCircle(
        Offset(w * 0.5, h * 0.5),
        w * 0.105,
        Paint()..color = const Color(0xFF22C55E),
      );
      canvas.drawCircle(
        Offset(w * 0.5, h * 0.5),
        w * 0.105,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    // 3. Linie osi jezdni
    _drawCenterLines(canvas, size, roadHalf);

    // 4. Torowisko tramwajowe
    if (scenario.hasTramTrackNorthSouth) {
      _drawTramTrack(canvas, Offset(w * 0.485, 0), Offset(w * 0.485, h));
      _drawTramTrack(canvas, Offset(w * 0.515, 0), Offset(w * 0.515, h));
    }
    if (scenario.hasTramTrackEastWest) {
      _drawTramTrack(canvas, Offset(0, h * 0.485), Offset(w, h * 0.485));
      _drawTramTrack(canvas, Offset(0, h * 0.515), Offset(w, h * 0.515));
    }

    // 5. Wyróżnienie drogi z pierwszeństwem (łamanym lub prostym)
    if (scenario.priorityHighlightPolyline != null &&
        scenario.priorityHighlightPolyline!.length >= 2) {
      final Path p = Path();
      final List<Offset> pts = scenario.priorityHighlightPolyline!;
      p.moveTo(pts.first.dx * w, pts.first.dy * h);
      for (int i = 1; i < pts.length; i++) {
        p.lineTo(pts[i].dx * w, pts[i].dy * h);
      }
      canvas.drawPath(
        p,
        Paint()
          ..color = const Color(0xFFF5B800).withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.045
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // 6. Oznakowanie wlotów (znaki i sygnalizatory)
    for (final LabApproachControl ctrl in scenario.controls) {
      _drawApproachControl(canvas, size, ctrl);
    }

    // 7. Policjant kierujący ruchem na środku
    if (scenario.policePose != LabPolicePose.none) {
      _drawPoliceOfficer(canvas, size, scenario.policePose);
    }

    // 8. Pojazdy (statyczne lub animowane)
    _drawVehicles(canvas, size);

    // 9. Punkt kolizji / wymuszenia pierwszeństwa
    if (outcome == _LabSimulationOutcome.collision ||
        (outcome == _LabSimulationOutcome.running &&
            collisionVehicleA != null &&
            progress > 0.72)) {
      _drawCollisionMarker(canvas, size);
    }
  }

  void _drawCenterLines(Canvas canvas, Size size, double roadHalf) {
    final double w = size.width;
    final double h = size.height;
    final Paint linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = 2.0;

    // Linie zatrzymania przed wlotem
    canvas.drawLine(
      Offset(w * 0.5, h * 0.5 + roadHalf),
      Offset(w * 0.5 + roadHalf, h * 0.5 + roadHalf),
      linePaint,
    );
    canvas.drawLine(
      Offset(w * 0.5 - roadHalf, h * 0.5 - roadHalf),
      Offset(w * 0.5, h * 0.5 - roadHalf),
      linePaint,
    );
    canvas.drawLine(
      Offset(w * 0.5 + roadHalf, h * 0.5 - roadHalf),
      Offset(w * 0.5 + roadHalf, h * 0.5),
      linePaint,
    );
    canvas.drawLine(
      Offset(w * 0.5 - roadHalf, h * 0.5),
      Offset(w * 0.5 - roadHalf, h * 0.5 + roadHalf),
      linePaint,
    );
  }

  void _drawTramTrack(Canvas canvas, Offset a, Offset b) {
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..strokeWidth = 2.2,
    );
  }

  void _drawApproachControl(
    Canvas canvas,
    Size size,
    LabApproachControl ctrl,
  ) {
    final double w = size.width;
    final double h = size.height;
    late Offset anchor;
    switch (ctrl.approach) {
      case LabApproach.south:
        anchor = Offset(w * 0.69, h * 0.70);
      case LabApproach.north:
        anchor = Offset(w * 0.31, h * 0.30);
      case LabApproach.east:
        anchor = Offset(w * 0.70, h * 0.31);
      case LabApproach.west:
        anchor = Offset(w * 0.30, h * 0.69);
    }

    if (ctrl.signCodes.isNotEmpty) {
      final String code = ctrl.signCodes.first;
      final bool isPriority = code == 'D-1';
      final bool isStop = code == 'B-20';
      final bool isRoundabout = code == 'C-12';
      final Color badgeColor = isPriority
          ? const Color(0xFFF5B800)
          : isStop
              ? const Color(0xFFD40000)
              : isRoundabout
                  ? const Color(0xFF0055A5)
                  : const Color(0xFFFFFFFF);
      canvas.drawCircle(anchor, 13, Paint()..color = badgeColor);
      canvas.drawCircle(
        anchor,
        13,
        Paint()
          ..color = isStop || isRoundabout
              ? Colors.white
              : const Color(0xFFD40000)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      _drawText(
        canvas,
        code,
        anchor,
        color: isStop || isRoundabout ? Colors.white : const Color(0xFF0F172A),
        fontSize: 8.5,
      );
    }

    if (ctrl.signal != LabSignalAspect.none) {
      final Offset sigPos = anchor + const Offset(0, -24);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: sigPos, width: 18, height: 22),
          const Radius.circular(5),
        ),
        Paint()..color = const Color(0xFF0F172A),
      );
      Color lightColor;
      String symbol = '';
      switch (ctrl.signal) {
        case LabSignalAspect.green:
          lightColor = const Color(0xFF10B981);
        case LabSignalAspect.red:
          lightColor = const Color(0xFFEF4444);
        case LabSignalAspect.redWithGreenArrowRight:
          lightColor = const Color(0xFFEF4444);
          symbol = '↱';
        case LabSignalAspect.greenArrowLeft:
          lightColor = const Color(0xFF10B981);
          symbol = '↰';
        case LabSignalAspect.flashingYellow:
          lightColor = const Color(0xFFF59E0B);
          symbol = '!';
        case LabSignalAspect.none:
          lightColor = Colors.grey;
      }
      canvas.drawCircle(sigPos, 5.5, Paint()..color = lightColor);
      if (symbol.isNotEmpty) {
        _drawText(
          canvas,
          symbol,
          sigPos + const Offset(13, 0),
          color: const Color(0xFF10B981),
          fontSize: 12,
        );
      }
    }
  }

  void _drawPoliceOfficer(Canvas canvas, Size size, LabPolicePose pose) {
    final Offset center = Offset(size.width * 0.5, size.height * 0.5);
    canvas.drawCircle(
      center,
      14,
      Paint()..color = const Color(0xFF0F172A),
    );
    canvas.drawCircle(
      center,
      11,
      Paint()..color = const Color(0xFF84CC16), // odblaskowa kamizelka
    );
    // Ramiona wskazujące otwarty kierunek
    final Paint armPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    if (pose == LabPolicePose.allowEastWest) {
      canvas.drawLine(
        center - const Offset(18, 0),
        center + const Offset(18, 0),
        armPaint,
      );
    } else {
      canvas.drawLine(
        center - const Offset(0, 18),
        center + const Offset(0, 18),
        armPaint,
      );
    }
    canvas.drawCircle(center, 5, Paint()..color = const Color(0xFF1E3A8A));
  }

  void _drawVehicles(Canvas canvas, Size size) {
    final List<String> sequence = selectedOrder.length == scenario.vehicles.length
        ? selectedOrder
        : scenario.expectedOrderIds;

    for (final LabVehicle v in scenario.vehicles) {
      Offset pos = v.startPosition;
      double angle = v.initialAngle;

      if (outcome == _LabSimulationOutcome.running ||
          outcome == _LabSimulationOutcome.passed ||
          outcome == _LabSimulationOutcome.collision) {
        final List<Offset> path =
            v.resolvePath(isRoundabout: scenario.isRoundabout);

        if (collisionVehicleA != null && collisionVehicleB != null) {
          // Animacja kolizji: oba pojazdy biorące udział w wymuszeniu zjeżdżają do środka
          if (v.id == collisionVehicleA || v.id == collisionVehicleB) {
            const Offset target = Offset(0.50, 0.50);
            final double t = Curves.easeInOut.transform(progress.clamp(0.0, 1.0));
            pos = Offset.lerp(v.startPosition, target, t * 0.85)!;
          }
        } else {
          // Animacja poprawnego przejazdu po kolei 1 -> 2 -> 3 -> 4
          final int seqIdx = sequence.indexOf(v.id).clamp(0, sequence.length - 1);
          final double slice = 1.0 / sequence.length;
          final double localT =
              ((progress - seqIdx * slice) / slice).clamp(0.0, 1.0);
          final _PathSample sample = _samplePath(path, localT);
          pos = sample.position;
          if (localT > 0.01) {
            angle = sample.angle;
          }
        }
      }

      _drawSingleVehicle(
        canvas,
        size,
        v,
        Offset(pos.dx * size.width, pos.dy * size.height),
        angle,
      );
    }
  }

  void _drawSingleVehicle(
    Canvas canvas,
    Size size,
    LabVehicle v,
    Offset center,
    double angle,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);

    final bool isTram = v.type == LabVehicleType.tram;
    final bool isCyclist = v.type == LabVehicleType.cyclist;
    final double bodyW = isTram ? 46 : (isCyclist ? 26 : 36);
    final double bodyH = isTram ? 20 : (isCyclist ? 14 : 22);

    // Cień
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 2), width: bodyW, height: bodyH),
        Radius.circular(isTram ? 4 : 6),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.25),
    );

    // Nadwozie
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: bodyW, height: bodyH),
        Radius.circular(isTram ? 4 : 6),
      ),
      Paint()..color = v.color,
    );

    // Przednia szyba / kierunek przodu
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(bodyW * 0.22, 0),
          width: bodyW * 0.24,
          height: bodyH * 0.72,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );

    // Kogut dla pojazdu uprzywilejowanego
    if (v.type == LabVehicleType.emergency) {
      canvas.drawCircle(
        Offset.zero,
        4.5,
        Paint()..color = const Color(0xFFEF4444),
      );
    }

    canvas.restore();

    // Etykieta pojazdu (A, B, C, D) + numer kolejności (1..4)
    _drawText(
      canvas,
      v.id,
      center,
      color: Colors.white,
      fontSize: 12,
    );

    final int orderIdx = selectedOrder.indexOf(v.id);
    if (orderIdx >= 0) {
      final Offset badgeCenter = center + const Offset(16, -16);
      canvas.drawCircle(
        badgeCenter,
        11,
        Paint()..color = const Color(0xFF0F172A),
      );
      canvas.drawCircle(
        badgeCenter,
        11,
        Paint()
          ..color = const Color(0xFFF5B800)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      _drawText(
        canvas,
        '${orderIdx + 1}',
        badgeCenter,
        color: Colors.white,
        fontSize: 11,
      );
    }

    // Strzałka kierunku manewru obok pojazdu na starcie
    if (outcome == _LabSimulationOutcome.idle) {
      final String arrow = v.maneuver == LabManeuver.left
          ? '↰'
          : v.maneuver == LabManeuver.right
              ? '↱'
              : '↑';
      _drawText(
        canvas,
        arrow,
        center + const Offset(-18, 16),
        color: Colors.white,
        fontSize: 13,
      );
    }
  }

  void _drawCollisionMarker(Canvas canvas, Size size) {
    final Offset center = Offset(size.width * 0.5, size.height * 0.5);
    canvas.drawCircle(
      center,
      28,
      Paint()..color = const Color(0xFFEF4444).withValues(alpha: 0.25),
    );
    canvas.drawCircle(
      center,
      18,
      Paint()..color = const Color(0xFFEF4444),
    );
    _drawText(
      canvas,
      '✕',
      center,
      color: Colors.white,
      fontSize: 18,
    );
  }

  _PathSample _samplePath(List<Offset> pts, double t) {
    if (pts.isEmpty) {
      return const _PathSample(Offset(0.5, 0.5), 0.0);
    }
    if (pts.length == 1 || t <= 0.0) {
      final double a = pts.length > 1
          ? math.atan2(pts[1].dy - pts[0].dy, pts[1].dx - pts[0].dx)
          : 0.0;
      return _PathSample(pts.first, a);
    }
    if (t >= 1.0) {
      final int last = pts.length - 1;
      final double a = math.atan2(
        pts[last].dy - pts[last - 1].dy,
        pts[last].dx - pts[last - 1].dx,
      );
      return _PathSample(pts.last, a);
    }

    double totalLen = 0;
    final List<double> segLens = <double>[];
    for (int i = 0; i < pts.length - 1; i++) {
      final double l = (pts[i + 1] - pts[i]).distance;
      segLens.add(l);
      totalLen += l;
    }
    if (totalLen == 0) return _PathSample(pts.first, 0.0);

    double target = t * totalLen;
    for (int i = 0; i < segLens.length; i++) {
      final double l = segLens[i];
      if (target <= l || i == segLens.length - 1) {
        final double frac = l == 0 ? 0.0 : (target / l).clamp(0.0, 1.0);
        final Offset pos = Offset.lerp(pts[i], pts[i + 1], frac)!;
        final double a = math.atan2(
          pts[i + 1].dy - pts[i].dy,
          pts[i + 1].dx - pts[i].dx,
        );
        return _PathSample(pos, a);
      }
      target -= l;
    }
    return _PathSample(pts.last, 0.0);
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset center, {
    required Color color,
    required double fontSize,
  }) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _IntersectionLabPainter oldDelegate) {
    return oldDelegate.scenario.id != scenario.id ||
        oldDelegate.progress != progress ||
        oldDelegate.outcome != outcome ||
        oldDelegate.selectedOrder.length != selectedOrder.length ||
        oldDelegate.collisionVehicleA != collisionVehicleA;
  }
}

class _PathSample {
  final Offset position;
  final double angle;
  const _PathSample(this.position, this.angle);
}
