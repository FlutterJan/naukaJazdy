import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/signs/models/twin_signs_catalog.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Zakładka aktywna w module „Bliźniacze Znaki WORD”.
enum TwinSignsSubMode { compare, duel }

@immutable
class _TwinDuelRecord {
  final TwinSignDuelScenario scenario;
  final String? selectedCode;
  final bool timedOut;
  final int spentSeconds;

  const _TwinDuelRecord({
    required this.scenario,
    required this.selectedCode,
    required this.timedOut,
    required this.spentSeconds,
  });

  bool get isCorrect => !timedOut && selectedCode == scenario.correctCode;
}

/// Interaktywny moduł treningowy „Bliźniacze Znaki WORD (25 Par)”:
/// 1) Porównywarka 1:1 z tabelą „Co wolno / Czego nie wolno”
/// 2) Szybki Pojedynek WORD (Duel Quiz — 8 sekund na wskazanie właściwej tarczy)
class TwinSignsDuelView extends StatefulWidget {
  final double uiWidth;
  final int duelQuestionCount;
  final int duelSecondsPerQuestion;
  final TwinSignsSubMode initialSubMode;
  final int? randomSeed;
  final bool shuffleDuelScenarios;

  const TwinSignsDuelView({
    super.key,
    required this.uiWidth,
    this.duelQuestionCount = 12,
    this.duelSecondsPerQuestion = 8,
    this.initialSubMode = TwinSignsSubMode.compare,
    this.randomSeed,
    this.shuffleDuelScenarios = true,
  });

  @override
  State<TwinSignsDuelView> createState() => _TwinSignsDuelViewState();
}

class _TwinSignsDuelViewState extends State<TwinSignsDuelView> {
  static const String _duelBestScoreKey = 'twin_signs_duel_best_score_v1';

  late TwinSignsSubMode _subMode;
  int _pairIndex = 0;
  int _leftEntryIndex = 0;
  int _rightEntryIndex = 1;

  // Stan pojedynku Duel Quiz (8 s).
  List<TwinSignDuelScenario> _scenarios = const <TwinSignDuelScenario>[];
  final List<_TwinDuelRecord> _records = <_TwinDuelRecord>[];
  int _duelIndex = 0;
  String? _selectedCode;
  bool _timedOut = false;
  late int _remainingSeconds;
  int _correctCount = 0;
  int _currentStreak = 0;
  int _maxStreak = 0;
  int _bestDuelScore = 0;
  bool _isDuelFinished = false;
  Timer? _duelTimer;
  final Stopwatch _duelStopwatch = Stopwatch();
  int _duelElapsedSeconds = 0;

  final FocusNode _keyboardFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _subMode = widget.initialSubMode;
    _remainingSeconds = math.max(1, widget.duelSecondsPerQuestion);
    _loadBestScore();
    if (_subMode == TwinSignsSubMode.duel) {
      _startDuel();
    }
  }

  @override
  void dispose() {
    _duelTimer?.cancel();
    _duelStopwatch.stop();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadBestScore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _bestDuelScore = prefs.getInt(_duelBestScoreKey) ?? 0;
      });
    } catch (_) {}
  }

  void _selectPair(int index) {
    final safeIndex = index.clamp(0, wordTwinSignsCatalog.length - 1);
    HapticService.lightImpact();
    setState(() {
      _pairIndex = safeIndex;
      _leftEntryIndex = 0;
      _rightEntryIndex =
          wordTwinSignsCatalog[safeIndex].entries.length > 1 ? 1 : 0;
    });
  }

  void _switchSubMode(TwinSignsSubMode nextMode) {
    if (_subMode == nextMode) return;
    HapticService.lightImpact();
    if (nextMode == TwinSignsSubMode.duel) {
      setState(() => _subMode = nextMode);
      _startDuel();
    } else {
      _duelTimer?.cancel();
      _duelStopwatch.stop();
      setState(() => _subMode = nextMode);
    }
  }

  void _startDuel() {
    _duelTimer?.cancel();
    final generated = buildTwinSignDuelScenarios(
      count: widget.duelQuestionCount,
      randomSeed: widget.randomSeed,
      shuffle: widget.shuffleDuelScenarios,
    );
    _duelStopwatch
      ..reset()
      ..start();

    setState(() {
      _subMode = TwinSignsSubMode.duel;
      _scenarios = generated;
      _records.clear();
      _duelIndex = 0;
      _selectedCode = null;
      _timedOut = false;
      _remainingSeconds = math.max(1, widget.duelSecondsPerQuestion);
      _correctCount = 0;
      _currentStreak = 0;
      _maxStreak = 0;
      _isDuelFinished = false;
      _duelElapsedSeconds = 0;
    });
    _startDuelTimer();
  }

  void _startDuelTimer() {
    _duelTimer?.cancel();
    _remainingSeconds = math.max(1, widget.duelSecondsPerQuestion);
    _duelTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted ||
          _subMode != TwinSignsSubMode.duel ||
          _isDuelFinished ||
          _hasAnsweredDuel) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _handleDuelTimeout();
      } else {
        setState(() {
          _remainingSeconds -= 1;
        });
      }
    });
  }

  bool get _hasAnsweredDuel => _selectedCode != null || _timedOut;

  void _handleSelectDuelSign(String code) {
    if (_hasAnsweredDuel || _isDuelFinished || _scenarios.isEmpty) return;
    _duelTimer?.cancel();
    final scenario = _scenarios[_duelIndex];
    final bool isCorrect = code == scenario.correctCode;
    final int spent =
        math.max(1, widget.duelSecondsPerQuestion - _remainingSeconds);

    if (isCorrect) {
      HapticService.mediumImpact();
      _correctCount += 1;
      _currentStreak += 1;
      if (_currentStreak > _maxStreak) {
        _maxStreak = _currentStreak;
      }
    } else {
      HapticService.heavyImpact();
      _currentStreak = 0;
    }

    _records.add(
      _TwinDuelRecord(
        scenario: scenario,
        selectedCode: code,
        timedOut: false,
        spentSeconds: spent,
      ),
    );

    setState(() {
      _selectedCode = code;
    });
  }

  void _handleDuelTimeout() {
    if (_hasAnsweredDuel || _isDuelFinished || _scenarios.isEmpty) return;
    HapticService.heavyImpact();
    final scenario = _scenarios[_duelIndex];
    _currentStreak = 0;
    _records.add(
      _TwinDuelRecord(
        scenario: scenario,
        selectedCode: null,
        timedOut: true,
        spentSeconds: widget.duelSecondsPerQuestion,
      ),
    );
    setState(() {
      _remainingSeconds = 0;
      _timedOut = true;
    });
  }

  Future<void> _goToNextDuel() async {
    HapticService.lightImpact();
    if (_duelIndex + 1 < _scenarios.length) {
      setState(() {
        _duelIndex += 1;
        _selectedCode = null;
        _timedOut = false;
      });
      _startDuelTimer();
      return;
    }

    _duelTimer?.cancel();
    _duelStopwatch.stop();
    final int elapsed = math.max(1, _duelStopwatch.elapsed.inSeconds);
    if (_correctCount > _bestDuelScore) {
      _bestDuelScore = _correctCount;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_duelBestScoreKey, _bestDuelScore);
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _isDuelFinished = true;
      _duelElapsedSeconds = elapsed;
    });
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || _subMode != TwinSignsSubMode.duel) {
      return KeyEventResult.ignored;
    }
    if (_isDuelFinished || _scenarios.isEmpty) return KeyEventResult.ignored;

    final scenario = _scenarios[_duelIndex];
    if (!_hasAnsweredDuel) {
      final int? pickIndex = switch (event.logicalKey) {
        LogicalKeyboardKey.digit1 || LogicalKeyboardKey.numpad1 => 0,
        LogicalKeyboardKey.digit2 || LogicalKeyboardKey.numpad2 => 1,
        LogicalKeyboardKey.digit3 || LogicalKeyboardKey.numpad3 => 2,
        LogicalKeyboardKey.digit4 || LogicalKeyboardKey.numpad4 => 3,
        _ => null,
      };
      if (pickIndex != null && pickIndex < scenario.candidateCodes.length) {
        _handleSelectDuelSign(scenario.candidateCodes[pickIndex]);
        return KeyEventResult.handled;
      }
    } else if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      _goToNextDuel();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  String? _resolveOfficialAssetPath(String code) {
    if (!RoadSignRepository.instance.isInitialized) return null;
    for (final RoadSignModel sign in RoadSignRepository.instance.allSigns) {
      if (sign.code == code) {
        return sign.officialAssetPath;
      }
    }
    return null;
  }

  Duration _animDuration(BuildContext context) {
    return MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
  }

  void _openAllPairsSheet(AppColorExtension colors) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, controller) {
            return Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          T.t('25 Par Bliźniaczych Znaków WORD'),
                          style: AppTypography.titleMedium.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: controller,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: wordTwinSignsCatalog.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final group = wordTwinSignsCatalog[i];
                      final bool selected = i == _pairIndex;
                      return Material(
                        color: selected
                            ? colors.primary.withValues(alpha: 0.1)
                            : colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            Navigator.of(sheetCtx).pop();
                            _selectPair(i);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? colors.primary
                                        : colors.card,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${group.indexNumber}',
                                    style: AppTypography.labelMedium.copyWith(
                                      color: selected
                                          ? Colors.white
                                          : colors.textPrimary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    group.titlePl,
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: colors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: colors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final horizontalPad = widget.uiWidth * 0.042;

    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(horizontalPad, 6, horizontalPad, 8),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _SubModeSegmentButton(
                      key: const Key('twin_tab_compare'),
                      icon: Icons.compare_rounded,
                      label: T.t('Porównanie 1:1 (25 par)'),
                      selected: _subMode == TwinSignsSubMode.compare,
                      duration: _animDuration(context),
                      onTap: () => _switchSubMode(TwinSignsSubMode.compare),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _SubModeSegmentButton(
                      key: const Key('twin_tab_duel'),
                      icon: Icons.flash_on_rounded,
                      label: T.t('Pojedynek 8 s'),
                      selected: _subMode == TwinSignsSubMode.duel,
                      duration: _animDuration(context),
                      onTap: () => _switchSubMode(TwinSignsSubMode.duel),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _subMode == TwinSignsSubMode.compare
                ? _buildCompareView(colors, horizontalPad)
                : (_isDuelFinished
                    ? _buildDuelResultsView(colors, horizontalPad)
                    : _buildDuelQuestionView(colors, horizontalPad)),
          ),
        ],
      ),
    );
  }

  Widget _buildCompareView(AppColorExtension colors, double horizontalPad) {
    final group = wordTwinSignsCatalog[_pairIndex];
    final int safeLeft = _leftEntryIndex.clamp(0, group.entries.length - 1);
    final int safeRight = _rightEntryIndex.clamp(0, group.entries.length - 1);
    final leftEntry = group.entries[safeLeft];
    final rightEntry = group.entries[safeRight];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(horizontalPad, 4, horizontalPad, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${group.indexNumber} / ${wordTwinSignsCatalog.length}',
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                key: const Key('twin_all_pairs_button'),
                onPressed: () => _openAllPairsSheet(colors),
                icon: const Icon(Icons.list_alt_rounded, size: 18),
                label: Text(T.t('Lista 25 par')),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            group.titlePl,
            style: AppTypography.titleLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),

          // Tarcze obok siebie
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _TwinSignShieldColumn(
                        sideLabel: T.t('LEWY ZNAK'),
                        entry: leftEntry,
                        officialAssetPath:
                            _resolveOfficialAssetPath(leftEntry.canvasCode),
                        accent: colors.primary,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 38, left: 6, right: 6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.warningSurface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: colors.warning.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          'VS',
                          style: AppTypography.labelMedium.copyWith(
                            color: colors.warning,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _TwinSignShieldColumn(
                        sideLabel: T.t('PRAWY ZNAK'),
                        entry: rightEntry,
                        officialAssetPath:
                            _resolveOfficialAssetPath(rightEntry.canvasCode),
                        accent: colors.secondary,
                      ),
                    ),
                  ],
                ),
                if (group.entries.length > 2) ...[
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      for (int i = 0; i < group.entries.length; i++)
                        ChoiceChip(
                          label: Text(group.entries[i].code),
                          selected: i == safeRight,
                          onSelected: (_) {
                            setState(() {
                              _rightEntryIndex = i;
                              if (_leftEntryIndex == i) {
                                _leftEntryIndex = i == 0 ? 1 : 0;
                              }
                            });
                          },
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Tabela kluczowych różnic („Co wolno przy lewym znaku, a czego nie wolno przy prawym”)
          AppCard(
            key: const Key('twin_diff_table_card'),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  T.t('Kluczowe różnice: co wolno, a czego kategorycznie nie wolno'),
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                _ComparisonTableRow(
                  rowTitle: T.t('Co WOLNO'),
                  rowColor: colors.success,
                  rowSurface: colors.successSurface,
                  leftCode: leftEntry.code,
                  leftText: leftEntry.allowedPl,
                  rightCode: rightEntry.code,
                  rightText: rightEntry.allowedPl,
                ),
                const SizedBox(height: 10),
                _ComparisonTableRow(
                  rowTitle: T.t('Czego KATEGORYCZNIE NIE WOLNO'),
                  rowColor: colors.error,
                  rowSurface: colors.errorSurface,
                  leftCode: leftEntry.code,
                  leftText: leftEntry.forbiddenPl,
                  rightCode: rightEntry.code,
                  rightText: rightEntry.forbiddenPl,
                ),
                const SizedBox(height: 10),
                _ComparisonTableRow(
                  rowTitle: T.t('Różnica 1:1 na egzaminie'),
                  rowColor: colors.primary,
                  rowSurface: colors.primary.withValues(alpha: 0.08),
                  leftCode: leftEntry.code,
                  leftText: leftEntry.keyDifferencePl,
                  rightCode: rightEntry.code,
                  rightText: rightEntry.keyDifferencePl,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Pułapka WORD
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.warningSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.warning.withValues(alpha: 0.4)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, color: colors.warning),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        T.t('Pułapka egzaminacyjna WORD'),
                        style: AppTypography.labelLarge.copyWith(
                          color: colors.warning,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        group.wordTrapSummaryPl,
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textPrimary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('twin_prev_pair_button'),
                  onPressed: _pairIndex > 0
                      ? () => _selectPair(_pairIndex - 1)
                      : null,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: Text(T.t('Poprzednia')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('twin_next_pair_button'),
                  onPressed: _pairIndex + 1 < wordTwinSignsCatalog.length
                      ? () => _selectPair(_pairIndex + 1)
                      : null,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: Text(T.t('Następna')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              key: const Key('twin_start_duel_button'),
              onPressed: _startDuel,
              icon: const Icon(Icons.flash_on_rounded),
              label: Text(
                T.t('Sprawdź się w Pojedynku WORD (8 s)'),
                style: AppTypography.titleSmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDuelQuestionView(AppColorExtension colors, double horizontalPad) {
    if (_scenarios.isEmpty) {
      return Center(
        child: Text(
          T.t('Brak scenariuszy pojedynkowych.'),
          style: AppTypography.bodyMedium.copyWith(color: colors.textSecondary),
        ),
      );
    }

    final scenario = _scenarios[_duelIndex];
    final group = wordTwinSignsCatalog.firstWhere(
      (g) => g.id == scenario.groupId,
      orElse: () => wordTwinSignsCatalog.first,
    );
    final bool answered = _hasAnsweredDuel;
    final double ratio = widget.duelSecondsPerQuestion > 0
        ? (_remainingSeconds / widget.duelSecondsPerQuestion).clamp(0.0, 1.0)
        : 0.0;

    final Color timerColor;
    if (_timedOut || _remainingSeconds <= 2) {
      timerColor = colors.error;
    } else if (_remainingSeconds <= 4) {
      timerColor = colors.warning;
    } else {
      timerColor = colors.success;
    }

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(horizontalPad, 4, horizontalPad, 6),
          child: Column(
            children: [
              Row(
                children: [
                  _DuelChip(
                    label: '${_duelIndex + 1} / ${_scenarios.length}',
                    fg: colors.textPrimary,
                    bg: colors.surfaceElevated,
                  ),
                  const SizedBox(width: 8),
                  _DuelChip(
                    label: T.tf('Wynik: {count}', {'count': _correctCount}),
                    fg: colors.success,
                    bg: colors.successSurface,
                  ),
                  if (_currentStreak >= 2) ...[
                    const SizedBox(width: 8),
                    _DuelChip(
                      label: T.tf('Seria {streak}', {'streak': _currentStreak}),
                      fg: colors.proGold,
                      bg: colors.warningSurface,
                    ),
                  ],
                  const Spacer(),
                  _DuelChip(
                    key: const Key('twin_duel_timer_chip'),
                    icon: Icons.timer_outlined,
                    label: _timedOut ? '0 s' : '$_remainingSeconds s',
                    fg: timerColor,
                    bg: timerColor.withValues(alpha: 0.14),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 7,
                  backgroundColor: colors.surfaceElevated,
                  valueColor: AlwaysStoppedAnimation<Color>(timerColor),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(horizontalPad, 6, horizontalPad, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        T.t('SYTUACJA DROGOWA — WSKAŻ WŁAŚCIWY ZNAK'),
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        scenario.situationPl,
                        style: AppTypography.titleMedium.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0; i < scenario.candidateCodes.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(
                        child: _buildDuelCandidateCard(
                          colors: colors,
                          candidateCode: scenario.candidateCodes[i],
                          group: group,
                          scenario: scenario,
                          answered: answered,
                        ),
                      ),
                    ],
                  ],
                ),
                if (answered) ...[
                  const SizedBox(height: 14),
                  _buildDuelFeedbackBanner(colors, scenario),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      key: const Key('twin_duel_next_button'),
                      onPressed: _goToNextDuel,
                      icon: Icon(
                        _duelIndex + 1 < _scenarios.length
                            ? Icons.arrow_forward_rounded
                            : Icons.flag_rounded,
                      ),
                      label: Text(
                        _duelIndex + 1 < _scenarios.length
                            ? T.t('Następny pojedynek →')
                            : T.t('Zobacz wynik pojedynku'),
                        style: AppTypography.titleSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDuelCandidateCard({
    required AppColorExtension colors,
    required String candidateCode,
    required TwinSignGroup group,
    required TwinSignDuelScenario scenario,
    required bool answered,
  }) {
    final entry = group.findEntry(candidateCode);
    final String category = entry?.category ??
        candidateCode.split('-').first.replaceAll(RegExp(r'[^A-Z]'), '');
    final bool isCorrect = candidateCode == scenario.correctCode;
    final bool isSelected = candidateCode == _selectedCode;

    Color bg = colors.card;
    Color borderColor = colors.border;
    double borderWidth = 1.2;

    if (answered) {
      if (isCorrect) {
        bg = colors.successSurface;
        borderColor = colors.success;
        borderWidth = 2.0;
      } else if (isSelected) {
        bg = colors.errorSurface;
        borderColor = colors.error;
        borderWidth = 2.0;
      }
    }

    return Semantics(
      button: true,
      label: answered ? candidateCode : T.t('Wybierz tarczę znaku'),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: Key('twin_duel_option_$candidateCode'),
          borderRadius: BorderRadius.circular(18),
          onTap: answered ? null : () => _handleSelectDuelSign(candidateCode),
          child: AnimatedContainer(
            duration: _animDuration(context),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor, width: borderWidth),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: colors.border.withValues(alpha: 0.6),
                    ),
                  ),
                  child: RoadSignBadge(
                    code: candidateCode,
                    category: category.isEmpty ? 'B' : category,
                    officialAssetPath: _resolveOfficialAssetPath(candidateCode),
                    size: 92,
                    showCodeLabel: answered,
                    interactiveZoomOnTap: false,
                  ),
                ),
                if (answered && entry != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    entry.titlePl,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDuelFeedbackBanner(
    AppColorExtension colors,
    TwinSignDuelScenario scenario,
  ) {
    final bool ok = !_timedOut && _selectedCode == scenario.correctCode;
    final Color accent = ok ? colors.success : colors.error;
    final Color surface = ok ? colors.successSurface : colors.errorSurface;
    final String heading = ok
        ? T.tf('Brawo! Właściwy znak to {code}', {'code': scenario.correctCode})
        : (_timedOut
            ? T.tf('Czas minął (8 s)! Poprawny znak: {code}',
                {'code': scenario.correctCode})
            : T.tf('Pomyłka! Poprawny znak to {code}',
                {'code': scenario.correctCode}));

    return Container(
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
                ok ? Icons.verified_rounded : Icons.info_outline_rounded,
                size: 18,
                color: accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  heading,
                  style: AppTypography.titleSmall.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            scenario.explanationPl,
            style: AppTypography.bodySmall.copyWith(
              color: colors.textPrimary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDuelResultsView(AppColorExtension colors, double horizontalPad) {
    final int total = _scenarios.length;
    final int accuracyPct =
        total > 0 ? ((_correctCount / total) * 100).round() : 0;
    final bool isHigh = total > 0 && (_correctCount / total) >= 0.8;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(horizontalPad, 10, horizontalPad, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            padding: const EdgeInsets.all(20),
            borderColor: isHigh
                ? colors.success.withValues(alpha: 0.45)
                : colors.primary.withValues(alpha: 0.35),
            child: Column(
              children: [
                Icon(
                  isHigh ? Icons.emoji_events_rounded : Icons.flash_on_rounded,
                  size: 46,
                  color: isHigh ? colors.success : colors.primary,
                ),
                const SizedBox(height: 10),
                Text(
                  isHigh
                      ? T.t('Mistrz bliźniaczych znaków WORD!')
                      : T.t('Przejrzyj pomyłki i zagraj jeszcze raz'),
                  textAlign: TextAlign.center,
                  style: AppTypography.headlineSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '$_correctCount / $total ($accuracyPct%) • $_duelElapsedSeconds s • Max seria: $_maxStreak',
                  textAlign: TextAlign.center,
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              key: const Key('twin_duel_restart_button'),
              onPressed: _startDuel,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(T.t('Nowy pojedynek (8 s)')),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _switchSubMode(TwinSignsSubMode.compare),
            icon: const Icon(Icons.compare_rounded),
            label: Text(T.t('Wróć do tabeli różnic (25 par)')),
          ),
          const SizedBox(height: 18),
          for (final rec in _records) ...[
            AppCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(
                    rec.isCorrect
                        ? Icons.check_circle_rounded
                        : (rec.timedOut
                            ? Icons.timer_off_rounded
                            : Icons.cancel_rounded),
                    color: rec.isCorrect ? colors.success : colors.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rec.scenario.correctCode,
                          style: AppTypography.labelLarge.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rec.scenario.situationPl,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${rec.spentSeconds} s',
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _SubModeSegmentButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  const _SubModeSegmentButton({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: AnimatedContainer(
          duration: duration,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? colors.card : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? colors.primary : colors.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelMedium.copyWith(
                    color: selected ? colors.textPrimary : colors.textSecondary,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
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

class _TwinSignShieldColumn extends StatelessWidget {
  final String sideLabel;
  final TwinSignEntry entry;
  final String? officialAssetPath;
  final Color accent;

  const _TwinSignShieldColumn({
    required this.sideLabel,
    required this.entry,
    required this.officialAssetPath,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Column(
      children: [
        Text(
          sideLabel,
          style: AppTypography.labelSmall.copyWith(
            color: accent,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.border),
          ),
          child: RoadSignBadge(
            code: entry.canvasCode,
            category: entry.category,
            officialAssetPath: officialAssetPath,
            size: 86,
            showCodeLabel: false,
            interactiveZoomOnTap: true,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          entry.code,
          textAlign: TextAlign.center,
          style: AppTypography.titleSmall.copyWith(
            color: accent,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          entry.titlePl,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.labelSmall.copyWith(
            color: colors.textSecondary,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}

class _ComparisonTableRow extends StatelessWidget {
  final String rowTitle;
  final Color rowColor;
  final Color rowSurface;
  final String leftCode;
  final String leftText;
  final String rightCode;
  final String rightText;

  const _ComparisonTableRow({
    required this.rowTitle,
    required this.rowColor,
    required this.rowSurface,
    required this.leftCode,
    required this.leftText,
    required this.rightCode,
    required this.rightText,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: rowSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: rowColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rowTitle,
            style: AppTypography.labelMedium.copyWith(
              color: rowColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        leftCode,
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        leftText,
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textPrimary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                VerticalDivider(
                  width: 18,
                  thickness: 1,
                  color: rowColor.withValues(alpha: 0.25),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rightCode,
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.secondary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        rightText,
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textPrimary,
                          height: 1.35,
                        ),
                      ),
                    ],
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

class _DuelChip extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color fg;
  final Color bg;

  const _DuelChip({
    super.key,
    this.icon,
    required this.label,
    required this.fg,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
