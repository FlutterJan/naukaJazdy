import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/practical/models/osk_dashboard_warning_light.dart';
import 'package:nauka_jazdy/features/practical/widgets/osk_dashboard_warning_light_painter.dart';

/// Tryb pracy Wirtualnego Kokpitu Samochodu Egzaminacyjnego WORD.
enum OskCockpitSimulatorMode {
  exploration,
  quiz,
}

/// Wirtualny Kokpit Samochodu Egzaminacyjnego WORD — Symulator 32 Kontrolek
/// ostrzegawczych i informacyjnych z trybem eksploracji oraz szybkim egzaminem 10 pytań.
class OskDashboardWarningLightsSimulatorScreen extends StatefulWidget {
  final OskCockpitSimulatorMode initialMode;
  final int? quizSeed;

  const OskDashboardWarningLightsSimulatorScreen({
    super.key,
    this.initialMode = OskCockpitSimulatorMode.exploration,
    this.quizSeed,
  });

  @override
  State<OskDashboardWarningLightsSimulatorScreen> createState() =>
      _OskDashboardWarningLightsSimulatorScreenState();
}

class _OskDashboardWarningLightsSimulatorScreenState
    extends State<OskDashboardWarningLightsSimulatorScreen> {
  late OskCockpitSimulatorMode _mode;
  OskWarningLightColorGroup? _colorFilter;
  bool _ignitionTestAllLit = false;
  late OskDashboardWarningLight _selectedLight;

  // Stan trybu Szybkiego Egzaminu (10 pytań)
  late List<OskWarningLightQuizQuestion> _quizQuestions;
  int _quizIndex = 0;
  int? _selectedOptionIndex;
  int _correctCount = 0;
  bool _quizFinished = false;

  final FocusNode _keyboardFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _selectedLight = oskDashboardWarningLights32.first;
    _quizQuestions = buildOskWarningLightQuizQuestions(
      count: 10,
      seed: widget.quizSeed,
    );
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  bool _readReduceMotion(BuildContext context) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  void _handleBack() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      router?.go('/dashboard');
    }
  }

  void _switchMode(OskCockpitSimulatorMode nextMode) {
    if (_mode == nextMode) return;
    HapticService.selectionClick();
    setState(() {
      _mode = nextMode;
      if (nextMode == OskCockpitSimulatorMode.quiz) {
        _restartQuiz();
      }
    });
  }

  void _restartQuiz() {
    _quizQuestions = buildOskWarningLightQuizQuestions(
      count: 10,
      seed: widget.quizSeed,
    );
    _quizIndex = 0;
    _selectedOptionIndex = null;
    _correctCount = 0;
    _quizFinished = false;
  }

  void _selectLight(OskDashboardWarningLight light) {
    HapticService.lightImpact();
    setState(() {
      _selectedLight = light;
    });
  }

  void _answerQuiz(int optionIndex) {
    if (_quizFinished || _selectedOptionIndex != null) return;
    final current = _quizQuestions[_quizIndex];
    final isCorrect = optionIndex == current.correctOptionIndex;
    if (isCorrect) {
      HapticService.lightImpact();
    } else {
      HapticService.mediumImpact();
    }
    setState(() {
      _selectedOptionIndex = optionIndex;
      if (isCorrect) {
        _correctCount += 1;
      }
    });
  }

  void _nextQuizQuestion() {
    if (_selectedOptionIndex == null) return;
    HapticService.selectionClick();
    setState(() {
      if (_quizIndex + 1 >= _quizQuestions.length) {
        _quizFinished = true;
      } else {
        _quizIndex += 1;
        _selectedOptionIndex = null;
      }
    });
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (_mode != OskCockpitSimulatorMode.quiz || _quizFinished) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    if (_selectedOptionIndex == null) {
      if (key == LogicalKeyboardKey.digit1 || key == LogicalKeyboardKey.keyA) {
        _answerQuiz(0);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.digit2 || key == LogicalKeyboardKey.keyB) {
        _answerQuiz(1);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.digit3 || key == LogicalKeyboardKey.keyC) {
        _answerQuiz(2);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.digit4 || key == LogicalKeyboardKey.keyD) {
        _answerQuiz(3);
        return KeyEventResult.handled;
      }
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.space) {
      _nextQuizQuestion();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  List<OskDashboardWarningLight> get _filteredLights {
    if (_colorFilter == null) return oskDashboardWarningLights32;
    return oskDashboardWarningLights32
        .where((light) => light.group == _colorFilter)
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool reduceMotion = _readReduceMotion(context);
    final double width = MediaQuery.of(context).size.width;
    final bool isDesktop = width >= 1024;

    return FocusTraversalGroup(
      child: Focus(
        focusNode: _keyboardFocusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            backgroundColor: colors.card,
            foregroundColor: colors.textPrimary,
            elevation: 0,
            leading: IconButton(
              key: const Key('cockpit_back_button'),
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: 'Wróć',
              onPressed: _handleBack,
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Wirtualny Kokpit WORD — 32 Kontrolki',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                Text(
                  'Symulator deski rozdzielczej samochodu egzaminacyjnego',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(height: 1, color: colors.border),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 28 : 16,
                vertical: 20,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1360),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ModeSwitcherBar(
                        mode: _mode,
                        onModeChanged: _switchMode,
                      ),
                      const SizedBox(height: 18),
                      if (isDesktop)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: _buildCockpitPanel(
                                colors: colors,
                                reduceMotion: reduceMotion,
                              ),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              flex: 5,
                              child: _mode == OskCockpitSimulatorMode.exploration
                                  ? _ExplorationDetailsPanel(
                                      light: _selectedLight,
                                      reduceMotion: reduceMotion,
                                    )
                                  : _buildQuizPanel(
                                      colors: colors,
                                      reduceMotion: reduceMotion,
                                    ),
                            ),
                          ],
                        )
                      else ...[
                        _buildCockpitPanel(
                          colors: colors,
                          reduceMotion: reduceMotion,
                        ),
                        const SizedBox(height: 18),
                        if (_mode == OskCockpitSimulatorMode.exploration)
                          _ExplorationDetailsPanel(
                            light: _selectedLight,
                            reduceMotion: reduceMotion,
                          )
                        else
                          _buildQuizPanel(
                            colors: colors,
                            reduceMotion: reduceMotion,
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCockpitPanel({
    required AppColorExtension colors,
    required bool reduceMotion,
  }) {
    final OskDashboardWarningLight activeLight =
        _mode == OskCockpitSimulatorMode.exploration
            ? _selectedLight
            : _quizQuestions[_quizIndex].light;

    final List<OskDashboardWarningLight> visibleLights =
        _mode == OskCockpitSimulatorMode.exploration
            ? _filteredLights
            : oskDashboardWarningLights32;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1220),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF1E293B), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Górna listwa kokpitu (zegary analogowo-cyfrowe + przycisk zapłonu)
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _mode == OskCockpitSimulatorMode.exploration
                          ? 'DESKA ROZDZIELCZA (32 KONTROLKI)'
                          : 'AKTYWNA KONTROLKA NA ZEGARACH',
                      style: AppTypography.labelSmall.copyWith(
                        color: const Color(0xFF94A3B8),
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _mode == OskCockpitSimulatorMode.exploration
                          ? 'Kliknij dowolną ikonę, aby ją zapalić i poznać zasady WORD'
                          : 'Pytanie ${_quizIndex + 1} z ${_quizQuestions.length} — zidentyfikuj zapaloną kontrolkę',
                      style: AppTypography.bodySmall.copyWith(
                        color: const Color(0xFFCBD5E1),
                      ),
                    ),
                  ],
                ),
              ),
              if (_mode == OskCockpitSimulatorMode.exploration)
                OutlinedButton.icon(
                  key: const Key('cockpit_ignition_test_button'),
                  onPressed: () {
                    HapticService.mediumImpact();
                    setState(() {
                      _ignitionTestAllLit = !_ignitionTestAllLit;
                    });
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _ignitionTestAllLit
                        ? const Color(0xFFF59E0B)
                        : const Color(0xFFE2E8F0),
                    side: BorderSide(
                      color: _ignitionTestAllLit
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFF334155),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(
                    _ignitionTestAllLit
                        ? Icons.flash_on_rounded
                        : Icons.power_settings_new_rounded,
                    size: 18,
                  ),
                  label: Text(
                    _ignitionTestAllLit ? 'Zapłon: TEST (32 ON)' : 'Test zapłonu',
                    style: AppTypography.labelMedium,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Pasek zegarów (RPM / Prędkość / Wybrana kontrolka)
          _CockpitGaugeHeader(
            activeLight: activeLight,
            hideName: _mode == OskCockpitSimulatorMode.quiz &&
                _selectedOptionIndex == null &&
                !_quizFinished,
            reduceMotion: reduceMotion,
          ),

          if (_mode == OskCockpitSimulatorMode.exploration) ...[
            const SizedBox(height: 16),
            _ColorFilterChips(
              selectedGroup: _colorFilter,
              onGroupSelected: (group) {
                HapticService.selectionClick();
                setState(() {
                  _colorFilter = group;
                });
              },
            ),
          ],

          const SizedBox(height: 16),
          // Siatka kontrolek na tarczy
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: visibleLights.map((light) {
              final bool isSelected = light.id == activeLight.id &&
                  !(_mode == OskCockpitSimulatorMode.quiz && _quizFinished);
              final bool isLit = _mode == OskCockpitSimulatorMode.exploration
                  ? (_ignitionTestAllLit || isSelected)
                  : isSelected;

              return Tooltip(
                message: _mode == OskCockpitSimulatorMode.exploration
                    ? '${light.number}. ${light.name}'
                    : 'Kontrolka #${light.number}',
                child: OskDashboardLightTile(
                  light: light,
                  isLit: isLit,
                  isSelected: isSelected,
                  size: 62,
                  reduceMotion: reduceMotion,
                  onTap: _mode == OskCockpitSimulatorMode.exploration
                      ? () => _selectLight(light)
                      : null,
                ),
              );
            }).toList(growable: false),
          ),
        ],
      ),
    );
  }

  Widget _buildQuizPanel({
    required AppColorExtension colors,
    required bool reduceMotion,
  }) {
    if (_quizFinished) {
      final int total = _quizQuestions.length;
      final bool passed = _correctCount >= 8;
      return Container(
        key: const Key('cockpit_quiz_summary_card'),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: passed ? colors.success : colors.warning,
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: (passed ? colors.success : colors.warning)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    passed ? Icons.verified_rounded : Icons.school_rounded,
                    color: passed ? colors.success : colors.warning,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Wynik Szybkiego Egzaminu z Kontrolek',
                        style: AppTypography.titleMedium.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      Text(
                        '$_correctCount / $total poprawnych odpowiedzi',
                        style: AppTypography.headlineSmall.copyWith(
                          color: passed ? colors.success : colors.warning,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              passed
                  ? 'Świetnie! Bezbłędnie rozpoznajesz kontrolki czerwone (zakaz jazdy), żółte oraz światła zewnętrzne przed egzaminem w WORD.'
                  : 'Warto jeszcze przejrzeć kontrolki w Trybie Eksploracji Kokpitu, szczególnie różnice między światłami przeciwmgłowymi oraz reakcję na czerwone kontrolki.',
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    key: const Key('cockpit_quiz_restart_button'),
                    onPressed: () {
                      HapticService.lightImpact();
                      setState(_restartQuiz);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Nowy egzamin (10 pytań)'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _switchMode(OskCockpitSimulatorMode.exploration),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.textPrimary,
                      side: BorderSide(color: colors.border),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.explore_outlined),
                    label: const Text('Eksploruj kokpit'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final question = _quizQuestions[_quizIndex];
    final bool answered = _selectedOptionIndex != null;
    final bool isCorrect =
        answered && _selectedOptionIndex == question.correctOptionIndex;

    return Container(
      key: const Key('cockpit_quiz_question_card'),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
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
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Pytanie ${_quizIndex + 1} / ${_quizQuestions.length}',
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.primary,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                'Wynik: $_correctCount',
                style: AppTypography.labelLarge.copyWith(
                  color: colors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Podczas jazdy zapaliła się ta kontrolka. Co musisz zrobić?',
            style: AppTypography.headlineSmall.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          ...List<Widget>.generate(question.options.length, (index) {
            final String letter = ['A', 'B', 'C', 'D'][index];
            final bool isThisSelected = _selectedOptionIndex == index;
            final bool isThisCorrect = index == question.correctOptionIndex;

            Color borderColor = colors.border;
            Color bgColor = colors.surfaceElevated;
            Color textColor = colors.textPrimary;

            if (answered) {
              if (isThisCorrect) {
                borderColor = colors.success;
                bgColor = colors.success.withValues(alpha: 0.12);
              } else if (isThisSelected) {
                borderColor = colors.error;
                bgColor = colors.error.withValues(alpha: 0.12);
              }
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: Key('cockpit_quiz_option_$index'),
                  onTap: answered ? null : () => _answerQuiz(index),
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    constraints: const BoxConstraints(minHeight: 52),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: borderColor,
                        width: isThisSelected || (answered && isThisCorrect)
                            ? 1.8
                            : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.card,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: borderColor),
                          ),
                          child: Text(
                            letter,
                            style: AppTypography.labelMedium.copyWith(
                              color: textColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            question.options[index],
                            style: AppTypography.bodyMedium.copyWith(
                              color: textColor,
                              fontWeight: isThisSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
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
          if (answered) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: (isCorrect ? colors.success : colors.error)
                    .withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: (isCorrect ? colors.success : colors.error)
                      .withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isCorrect
                        ? 'Poprawna odpowiedź! (${question.light.name})'
                        : 'Błąd — to kontrolka: ${question.light.name}',
                    style: AppTypography.titleSmall.copyWith(
                      color: isCorrect ? colors.success : colors.error,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    question.light.examTrap,
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              key: const Key('cockpit_quiz_next_button'),
              onPressed: _nextQuizQuestion,
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: Icon(
                _quizIndex + 1 >= _quizQuestions.length
                    ? Icons.flag_rounded
                    : Icons.arrow_forward_rounded,
              ),
              label: Text(
                _quizIndex + 1 >= _quizQuestions.length
                    ? 'Zakończ i zobacz wynik'
                    : 'Następne pytanie',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModeSwitcherBar extends StatelessWidget {
  final OskCockpitSimulatorMode mode;
  final ValueChanged<OskCockpitSimulatorMode> onModeChanged;

  const _ModeSwitcherBar({
    required this.mode,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeTabButton(
              key: const Key('cockpit_mode_exploration_button'),
              isSelected: mode == OskCockpitSimulatorMode.exploration,
              icon: Icons.dashboard_customize_rounded,
              label: 'Tryb Eksploracji Kokpitu (32)',
              onTap: () => onModeChanged(OskCockpitSimulatorMode.exploration),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _ModeTabButton(
              key: const Key('cockpit_mode_quiz_button'),
              isSelected: mode == OskCockpitSimulatorMode.quiz,
              icon: Icons.quiz_rounded,
              label: 'Szybki Egzamin z Kontrolek (10 pytań)',
              onTap: () => onModeChanged(OskCockpitSimulatorMode.quiz),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  final bool isSelected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ModeTabButton({
    super.key,
    required this.isSelected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: isSelected ? colors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.white : colors.textSecondary,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelLarge.copyWith(
                    color: isSelected ? Colors.white : colors.textPrimary,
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

class _CockpitGaugeHeader extends StatelessWidget {
  final OskDashboardWarningLight activeLight;
  final bool hideName;
  final bool reduceMotion;

  const _CockpitGaugeHeader({
    required this.activeLight,
    required this.hideName,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF060A12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1E293B)),
      ),
      child: Row(
        children: [
          OskDashboardLightTile(
            light: activeLight,
            isLit: true,
            isSelected: true,
            size: 74,
            reduceMotion: reduceMotion,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: activeLight.activeColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: activeLight.activeColor.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    hideName
                        ? 'KONTROLKA #${activeLight.number} • ROZPOZNAJ SYGNAŁ'
                        : '${activeLight.group.shortTag} • #${activeLight.number}',
                    style: AppTypography.labelSmall.copyWith(
                      color: activeLight.activeColor,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  hideName
                      ? 'Podczas jazdy zapaliła się powyższa kontrolka'
                      : activeLight.name,
                  style: AppTypography.titleMedium.copyWith(
                    color: const Color(0xFFF8FAFC),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hideName
                      ? 'Wybierz prawidłową reakcję kierowcy po prawej stronie / poniżej.'
                      : activeLight.group.description,
                  style: AppTypography.bodySmall.copyWith(
                    color: const Color(0xFF94A3B8),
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

class _ColorFilterChips extends StatelessWidget {
  final OskWarningLightColorGroup? selectedGroup;
  final ValueChanged<OskWarningLightColorGroup?> onGroupSelected;

  const _ColorFilterChips({
    required this.selectedGroup,
    required this.onGroupSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _FilterChipButton(
          key: const Key('cockpit_filter_all'),
          label: 'Wszystkie (${oskDashboardWarningLights32.length})',
          color: const Color(0xFF3B82F6),
          isSelected: selectedGroup == null,
          onTap: () => onGroupSelected(null),
        ),
        for (final group in OskWarningLightColorGroup.values)
          _FilterChipButton(
            key: Key('cockpit_filter_${group.name}'),
            label:
                '${group.label} (${oskDashboardWarningLights32.where((l) => l.group == group).length})',
            color: group.accentColor,
            isSelected: selectedGroup == group,
            onTap: () => onGroupSelected(group),
          ),
      ],
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChipButton({
    super.key,
    required this.label,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected
          ? color.withValues(alpha: 0.22)
          : const Color(0xFF111827),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? color : const Color(0xFF334155),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelMedium.copyWith(
                    color: isSelected
                        ? const Color(0xFFF8FAFC)
                        : const Color(0xFFCBD5E1),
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

class _ExplorationDetailsPanel extends StatelessWidget {
  final OskDashboardWarningLight light;
  final bool reduceMotion;

  const _ExplorationDetailsPanel({
    required this.light,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool canDrive = light.canContinueDriving;

    return AnimatedSwitcher(
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
      child: Container(
        key: ValueKey<String>(light.id),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                OskDashboardLightTile(
                  light: light,
                  isLit: true,
                  isSelected: true,
                  size: 62,
                  reduceMotion: reduceMotion,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KONTROLKA #${light.number} • ${light.group.label}',
                        style: AppTypography.labelSmall.copyWith(
                          color: light.activeColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        light.name,
                        style: AppTypography.headlineSmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _DetailSectionCard(
              icon: Icons.info_outline_rounded,
              accentColor: colors.primary,
              title: 'Co oznacza?',
              body: light.meaning,
            ),
            const SizedBox(height: 12),
            _DetailSectionCard(
              icon: canDrive
                  ? Icons.check_circle_outline_rounded
                  : Icons.pan_tool_rounded,
              accentColor: canDrive ? colors.success : colors.error,
              title: 'Czy wolno kontynuować jazdę na egzaminie w WORD?',
              badgeText: canDrive ? 'MOŻNA / OSTROŻNIE' : 'ZAKAZ DALSZEJ JAZDY',
              body: light.wordExamRule,
            ),
            const SizedBox(height: 12),
            _DetailSectionCard(
              icon: Icons.warning_amber_rounded,
              accentColor: colors.warning,
              title: 'Jaki jest najczęstszy haczyk w pytaniach testowych?',
              body: light.examTrap,
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailSectionCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String? badgeText;
  final String body;

  const _DetailSectionCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    this.badgeText,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accentColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              if (badgeText != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badgeText!,
                    style: AppTypography.labelSmall.copyWith(
                      color: accentColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
