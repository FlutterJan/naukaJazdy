import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/signs/services/road_sign_insights_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Tryb kontrastu rzutnika w sali wykładowej OSK.
enum ProjectorContrastMode {
  highContrastLight,
  highContrastDark,
}

/// Aktywne narzędzie wykładowcy na tablicy.
enum ClassroomAnnotationTool {
  none,
  laser,
  pen,
  arrow,
}

/// Kolory flamastra wykładowcy.
enum ClassroomMarkerColor {
  red(Color(0xFFEF4444), 'Czerwony'),
  yellow(Color(0xFFFACC15), 'Żółty'),
  green(Color(0xFF22C55E), 'Zielony');

  final Color color;
  final String labelPl;
  const ClassroomMarkerColor(this.color, this.labelPl);
}

/// Pojedyncze pociągnięcie rysikiem lub strzałką na tablicy wykładowcy.
@immutable
class ClassroomStroke {
  final List<Offset> points;
  final Color color;
  final bool isArrow;
  final double strokeWidth;

  const ClassroomStroke({
    required this.points,
    required this.color,
    this.isArrow = false,
    this.strokeWidth = 5.0,
  });

  ClassroomStroke copyWithPoint(Offset point) {
    return ClassroomStroke(
      points: <Offset>[...points, point],
      color: color,
      isArrow: isArrow,
      strokeWidth: strokeWidth,
    );
  }
}

/// Gotowy zestaw porównawczy znaków do szybkiego wywołania na wykładzie OSK.
@immutable
class _ClassroomPreset {
  final String id;
  final String label;
  final List<String> codes;

  const _ClassroomPreset({
    required this.id,
    required this.label,
    required this.codes,
  });
}

const List<_ClassroomPreset> _classroomPresets = <_ClassroomPreset>[
  _ClassroomPreset(
    id: 'parking',
    label: 'B-35..B-38 (Postój)',
    codes: <String>['B-35', 'B-36', 'B-37', 'B-38'],
  ),
  _ClassroomPreset(
    id: 'priority',
    label: 'D-1 / A-7 / B-20',
    codes: <String>['D-1', 'A-7', 'B-20', 'T-6a'],
  ),
  _ClassroomPreset(
    id: 'zones',
    label: 'Strefy D-40..D-43',
    codes: <String>['D-40', 'D-41', 'D-42', 'D-43'],
  ),
  _ClassroomPreset(
    id: 'signals',
    label: 'Sygnalizacja S-1..S-3',
    codes: <String>['S-1', 'S-2', 'S-3'],
  ),
];

/// Dedykowany ekran dla wykładowców i instruktorów szkół jazdy (Tryb 16:9 / Rzutnik).
///
/// Zapewnia:
/// - Porównywarkę znaków na żywo (1–4 znaki obok siebie) z pełną analizą WORD,
/// - Wirtualny wskaźnik laserowy i flamaster/strzałkę wykładowcy na ekranie,
/// - Natychmiastową wyszukiwarkę kodów z klawiatury (np. `B20`, `D40`),
/// - Przełącznik kontrastu rzutnika (High-Contrast Light / Dark).
class ClassroomBoardScreen extends StatefulWidget {
  final List<String> initialCodes;
  final List<RoadSignModel>? initialSigns;
  final ProjectorContrastMode initialContrastMode;

  const ClassroomBoardScreen({
    super.key,
    this.initialCodes = const <String>['B-35', 'B-36', 'B-37', 'B-38'],
    this.initialSigns,
    this.initialContrastMode = ProjectorContrastMode.highContrastLight,
  });

  @override
  State<ClassroomBoardScreen> createState() => _ClassroomBoardScreenState();
}

class _ClassroomBoardScreenState extends State<ClassroomBoardScreen> {
  final TextEditingController _quickCodeController = TextEditingController();
  final FocusNode _quickCodeFocusNode = FocusNode();
  final FocusNode _boardFocusNode = FocusNode();

  List<RoadSignModel> _allSigns = const <RoadSignModel>[];
  bool _isLoading = true;
  List<RoadSignModel> _selectedSigns = <RoadSignModel>[];
  int _activeSlotIndex = 0;

  late ProjectorContrastMode _contrastMode;
  ClassroomAnnotationTool _activeTool = ClassroomAnnotationTool.none;
  ClassroomMarkerColor _markerColor = ClassroomMarkerColor.red;

  final List<ClassroomStroke> _strokes = <ClassroomStroke>[];
  ClassroomStroke? _currentStroke;

  Offset? _laserPosition;
  final List<Offset> _laserTrail = <Offset>[];
  Timer? _laserFadeTimer;

  String _keyboardBuffer = '';
  Timer? _keyboardBufferTimer;
  String? _statusBannerText;
  Timer? _statusBannerTimer;

  int _languageIndex = 0;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _contrastMode = widget.initialContrastMode;
    _initSigns();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncSettingsFromContext();
  }

  @override
  void dispose() {
    _quickCodeController.dispose();
    _quickCodeFocusNode.dispose();
    _boardFocusNode.dispose();
    _laserFadeTimer?.cancel();
    _keyboardBufferTimer?.cancel();
    _statusBannerTimer?.cancel();
    super.dispose();
  }

  void _syncSettingsFromContext() {
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final settings = container.read(appSettingsProvider);
      _languageIndex = settings.language.legacyIndex;
    } catch (_) {
      _languageIndex = T.aktualnyJezyk;
    }
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  Future<void> _initSigns() async {
    List<RoadSignModel> loaded;
    if (widget.initialSigns != null && widget.initialSigns!.isNotEmpty) {
      loaded = widget.initialSigns!;
    } else {
      if (!RoadSignRepository.instance.isInitialized) {
        try {
          await RoadSignRepository.instance.ensureInitialized();
        } catch (_) {}
      }
      loaded = RoadSignRepository.instance.allSigns;
    }

    if (!mounted) return;
    setState(() {
      _allSigns = loaded;
      _selectedSigns = _resolveInitialSelection(loaded, widget.initialCodes);
      _isLoading = false;
    });
  }

  List<RoadSignModel> _resolveInitialSelection(
    List<RoadSignModel> signs,
    List<String> requestedCodes,
  ) {
    if (signs.isEmpty) return <RoadSignModel>[];
    final List<RoadSignModel> result = <RoadSignModel>[];
    for (final code in requestedCodes) {
      final match = _findSignByCodeFuzzy(signs, code);
      if (match != null && !result.any((s) => s.code == match.code)) {
        result.add(match);
      }
      if (result.length >= 4) break;
    }
    if (result.isEmpty) {
      result.addAll(signs.take(math.min(2, signs.length)));
    }
    return result;
  }

  RoadSignModel? _findSignByCodeFuzzy(
    List<RoadSignModel> signs,
    String rawCode,
  ) {
    final String compact = normalizeSignCode(rawCode);
    if (compact.isEmpty) return null;

    for (final sign in signs) {
      if (normalizeSignCode(sign.code) == compact) {
        return sign;
      }
    }
    for (final sign in signs) {
      if (normalizeSignCode(sign.code).startsWith(compact)) {
        return sign;
      }
    }
    return null;
  }

  void _showStatusBanner(String message) {
    _statusBannerTimer?.cancel();
    setState(() {
      _statusBannerText = message;
    });
    _statusBannerTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _statusBannerText = null;
        });
      }
    });
  }

  void _setSlotCount(int count) {
    if (_allSigns.isEmpty) return;
    HapticService.lightImpact();
    setState(() {
      final int clamped = count.clamp(1, 4);
      if (_selectedSigns.length > clamped) {
        _selectedSigns = _selectedSigns.take(clamped).toList();
      } else if (_selectedSigns.length < clamped) {
        final Set<String> usedCodes =
            _selectedSigns.map((s) => s.code).toSet();
        for (final candidate in _allSigns) {
          if (_selectedSigns.length >= clamped) break;
          if (usedCodes.add(candidate.code)) {
            _selectedSigns.add(candidate);
          }
        }
      }
      if (_activeSlotIndex >= _selectedSigns.length) {
        _activeSlotIndex = math.max(0, _selectedSigns.length - 1);
      }
    });
  }

  void _applyPreset(_ClassroomPreset preset) {
    if (_allSigns.isEmpty) return;
    HapticService.mediumImpact();
    final List<RoadSignModel> resolved =
        _resolveInitialSelection(_allSigns, preset.codes);
    if (resolved.isEmpty) return;
    setState(() {
      _selectedSigns = resolved;
      _activeSlotIndex = 0;
    });
    _showStatusBanner('Załadowano zestaw: ${preset.label}');
  }

  bool _switchActiveSlotToCode(String rawInput) {
    final String trimmed = rawInput.trim();
    if (trimmed.isEmpty || _allSigns.isEmpty) return false;

    final RoadSignModel? exact = _findSignByCodeFuzzy(_allSigns, trimmed);
    RoadSignModel? target = exact;
    if (target == null) {
      final results = searchRoadSigns(
        _allSigns,
        query: trimmed,
        languageIndex: _languageIndex,
      );
      if (results.isNotEmpty) {
        target = results.first;
      }
    }

    if (target == null) {
      _showStatusBanner('Nie znaleziono znaku dla kodu: ${trimmed.toUpperCase()}');
      return false;
    }

    HapticService.mediumImpact();
    setState(() {
      if (_selectedSigns.isEmpty) {
        _selectedSigns = <RoadSignModel>[target!];
        _activeSlotIndex = 0;
      } else {
        final int safeIndex = _activeSlotIndex.clamp(0, _selectedSigns.length - 1);
        _selectedSigns[safeIndex] = target!;
      }
    });
    _showStatusBanner('Slot ${_activeSlotIndex + 1} → ${target.code} (${target.namePl})');
    return true;
  }

  void _handleQuickCodeChanged(String value) {
    final String compact = normalizeSignCode(value);
    if (compact.length >= 2) {
      for (final sign in _allSigns) {
        if (normalizeSignCode(sign.code) == compact) {
          _switchActiveSlotToCode(compact);
          return;
        }
      }
    }
  }

  void _handleQuickCodeSubmitted(String value) {
    if (_switchActiveSlotToCode(value)) {
      _quickCodeController.clear();
    }
    _boardFocusNode.requestFocus();
  }

  KeyEventResult _handleGlobalKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (_activeTool != ClassroomAnnotationTool.none) {
        setState(() {
          _activeTool = ClassroomAnnotationTool.none;
          _laserPosition = null;
          _laserTrail.clear();
        });
        return KeyEventResult.handled;
      }
      if (_keyboardBuffer.isNotEmpty) {
        setState(() => _keyboardBuffer = '');
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    // Jeśli użytkownik pisze w polu wyszukiwarki, nie przechwytuj liter globalnie.
    if (_quickCodeFocusNode.hasFocus) {
      return KeyEventResult.ignored;
    }

    // Ctrl+Z lub Cmd+Z cofa ostatni rysunek
    final bool isUndoModifier = HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;
    if (isUndoModifier && event.logicalKey == LogicalKeyboardKey.keyZ) {
      _undoStroke();
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      if (_keyboardBuffer.isNotEmpty) {
        setState(() {
          _keyboardBuffer =
              _keyboardBuffer.substring(0, _keyboardBuffer.length - 1);
        });
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      if (_keyboardBuffer.isNotEmpty) {
        final String code = _keyboardBuffer;
        setState(() => _keyboardBuffer = '');
        _switchActiveSlotToCode(code);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    final String? ch = event.character;
    if (ch != null && RegExp(r'^[a-zA-Z0-9\-]$').hasMatch(ch)) {
      _keyboardBufferTimer?.cancel();
      final String nextBuffer = (_keyboardBuffer + ch.toUpperCase()).trim();
      setState(() {
        _keyboardBuffer = nextBuffer;
      });
      // Jeśli dokładnie pasuje do kodu (np. B20, D40, A7), przełącz natychmiast.
      final String compact = normalizeSignCode(nextBuffer);
      if (compact.length >= 2) {
        for (final sign in _allSigns) {
          if (normalizeSignCode(sign.code) == compact) {
            _switchActiveSlotToCode(compact);
            _keyboardBuffer = '';
            return KeyEventResult.handled;
          }
        }
      }
      _keyboardBufferTimer = Timer(const Duration(milliseconds: 1800), () {
        if (mounted && _keyboardBuffer.isNotEmpty) {
          final String pending = _keyboardBuffer;
          setState(() => _keyboardBuffer = '');
          _switchActiveSlotToCode(pending);
        }
      });
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  void _undoStroke() {
    if (_strokes.isEmpty) return;
    HapticService.lightImpact();
    setState(() {
      _strokes.removeLast();
    });
  }

  void _clearStrokes() {
    if (_strokes.isEmpty && _currentStroke == null) return;
    HapticService.mediumImpact();
    setState(() {
      _strokes.clear();
      _currentStroke = null;
    });
  }

  void _toggleContrastMode() {
    HapticService.lightImpact();
    setState(() {
      _contrastMode = _contrastMode == ProjectorContrastMode.highContrastLight
          ? ProjectorContrastMode.highContrastDark
          : ProjectorContrastMode.highContrastLight;
    });
  }

  Future<void> _openSignPickerForSlot(int slotIndex) async {
    if (_allSigns.isEmpty) return;
    HapticService.lightImpact();
    final RoadSignModel? picked = await showDialog<RoadSignModel>(
      context: context,
      builder: (dialogContext) => _SignPickerDialog(
        allSigns: _allSigns,
        languageIndex: _languageIndex,
        contrastMode: _contrastMode,
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _activeSlotIndex = slotIndex;
        if (slotIndex < _selectedSigns.length) {
          _selectedSigns[slotIndex] = picked;
        }
      });
    }
  }

  void _onAnnotationPointerDown(Offset localPosition) {
    if (_activeTool == ClassroomAnnotationTool.laser) {
      _laserFadeTimer?.cancel();
      setState(() {
        _laserPosition = localPosition;
        _laserTrail.add(localPosition);
        if (_laserTrail.length > 16) _laserTrail.removeAt(0);
      });
      return;
    }
    if (_activeTool == ClassroomAnnotationTool.pen ||
        _activeTool == ClassroomAnnotationTool.arrow) {
      setState(() {
        _currentStroke = ClassroomStroke(
          points: <Offset>[localPosition],
          color: _markerColor.color,
          isArrow: _activeTool == ClassroomAnnotationTool.arrow,
          strokeWidth: _activeTool == ClassroomAnnotationTool.arrow ? 5.5 : 4.5,
        );
      });
    }
  }

  void _onAnnotationPointerMove(Offset localPosition) {
    if (_activeTool == ClassroomAnnotationTool.laser) {
      _laserFadeTimer?.cancel();
      setState(() {
        _laserPosition = localPosition;
        _laserTrail.add(localPosition);
        if (_laserTrail.length > 16) _laserTrail.removeAt(0);
      });
      return;
    }
    if ((_activeTool == ClassroomAnnotationTool.pen ||
            _activeTool == ClassroomAnnotationTool.arrow) &&
        _currentStroke != null) {
      setState(() {
        _currentStroke = _currentStroke!.copyWithPoint(localPosition);
      });
    }
  }

  void _onAnnotationPointerUp() {
    if (_activeTool == ClassroomAnnotationTool.laser) {
      _laserFadeTimer?.cancel();
      _laserFadeTimer = Timer(
        _reduceMotion ? Duration.zero : const Duration(milliseconds: 650),
        () {
          if (mounted) {
            setState(() {
              _laserPosition = null;
              _laserTrail.clear();
            });
          }
        },
      );
      return;
    }
    if (_currentStroke != null) {
      setState(() {
        _strokes.add(_currentStroke!);
        _currentStroke = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final _ProjectorPalette palette = _ProjectorPalette.fromMode(
      _contrastMode,
      context.appColors,
    );

    return Focus(
      focusNode: _boardFocusNode,
      autofocus: true,
      onKeyEvent: _handleGlobalKeyEvent,
      child: Scaffold(
        key: const Key('classroom_board_screen'),
        backgroundColor: palette.background,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final Widget boardContent = _isLoading
                  ? Center(
                      child: CircularProgressIndicator(color: palette.accent),
                    )
                  : _buildBoardWithAnnotations(palette);

              if (constraints.maxWidth < 600 || constraints.maxHeight < 700) {
                return SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildTopControlBar(palette),
                      if (_statusBannerText != null) _buildStatusBanner(palette),
                      SizedBox(
                        height: (constraints.maxHeight * 0.55).clamp(280.0, 520.0),
                        child: boardContent,
                      ),
                      _buildBottomToolbar(palette),
                    ],
                  ),
                );
              }

              return Column(
                children: [
                  _buildTopControlBar(palette),
                  if (_statusBannerText != null) _buildStatusBanner(palette),
                  Expanded(child: boardContent),
                  _buildBottomToolbar(palette),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTopControlBar(_ProjectorPalette palette) {
    final bool isCompact = MediaQuery.sizeOf(context).width < 900;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: palette.toolbarBackground,
        border: Border(
          bottom: BorderSide(color: palette.border, width: 2),
        ),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: (MediaQuery.sizeOf(context).width - 32).clamp(200.0, 640.0),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  button: true,
                  label: T.t('Wróć'),
                  child: IconButton(
                    key: const Key('classroom_back_button'),
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: Icon(Icons.arrow_back_rounded, color: palette.textPrimary),
                    tooltip: T.t('Wróć'),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: palette.accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: palette.accent, width: 1.5),
                  ),
                  child: Icon(
                    Icons.cast_for_education_rounded,
                    color: palette.accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        T.t('Tablica Wykładowcy OSK'),
                        style: AppTypography.titleMedium.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        T.t('Tryb Rzutnika 16:9 • Wpisz kod z klawiatury (np. B20, D40)'),
                        style: AppTypography.bodySmall.copyWith(
                          color: palette.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Liczba znaków Split-Screen (1–4)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: palette.cardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.border, width: 1.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    T.t('Znaki:'),
                    style: AppTypography.labelMedium.copyWith(
                      color: palette.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                for (int count = 1; count <= 4; count++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: ChoiceChip(
                      key: Key('classroom_count_$count'),
                      label: Text('$count'),
                      selected: _selectedSigns.length == count,
                      onSelected: (_) => _setSlotCount(count),
                      selectedColor: palette.accent,
                      backgroundColor: palette.toolbarBackground,
                      labelStyle: AppTypography.labelLarge.copyWith(
                        color: _selectedSigns.length == count
                            ? palette.onAccent
                            : palette.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Szybka wyszukiwarka kodów
          SizedBox(
            width: isCompact ? 200 : 240,
            height: 44,
            child: TextField(
              key: const Key('classroom_quick_code_input'),
              controller: _quickCodeController,
              focusNode: _quickCodeFocusNode,
              onChanged: _handleQuickCodeChanged,
              onSubmitted: _handleQuickCodeSubmitted,
              style: AppTypography.titleSmall.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                hintText: T.t('Kod znaku (np. B20, D40)...'),
                hintStyle: AppTypography.bodySmall.copyWith(
                  color: palette.textSecondary,
                ),
                prefixIcon: Icon(
                  Icons.keyboard_rounded,
                  size: 18,
                  color: palette.accent,
                ),
                suffixIcon: IconButton(
                  key: const Key('classroom_quick_code_submit'),
                  icon: Icon(Icons.search_rounded, size: 18, color: palette.accent),
                  onPressed: () =>
                      _handleQuickCodeSubmitted(_quickCodeController.text),
                  tooltip: T.t('Przełącz znak'),
                ),
                filled: true,
                fillColor: palette.cardBackground,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: palette.border, width: 1.5),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: palette.border, width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: palette.accent, width: 2),
                ),
              ),
            ),
          ),
          // Przełącznik kontrastu rzutnika
          Semantics(
            button: true,
            label: T.t('Przełącz kontrast rzutnika'),
            child: OutlinedButton.icon(
              key: const Key('classroom_contrast_toggle'),
              onPressed: _toggleContrastMode,
              style: OutlinedButton.styleFrom(
                foregroundColor: palette.textPrimary,
                backgroundColor: palette.cardBackground,
                side: BorderSide(color: palette.border, width: 2),
                minimumSize: const Size(48, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: Icon(
                _contrastMode == ProjectorContrastMode.highContrastLight
                    ? Icons.dark_mode_rounded
                    : Icons.light_mode_rounded,
                color: palette.accent,
                size: 18,
              ),
              label: Text(
                _contrastMode == ProjectorContrastMode.highContrastLight
                    ? T.t('Kontrast: Jasny')
                    : T.t('Kontrast: Ciemny'),
                style: AppTypography.labelLarge.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBanner(_ProjectorPalette palette) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color: palette.accent,
      child: Text(
        _statusBannerText!,
        textAlign: TextAlign.center,
        style: AppTypography.labelLarge.copyWith(
          color: palette.onAccent,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildBoardWithAnnotations(_ProjectorPalette palette) {
    final bool drawingEnabled = _activeTool != ClassroomAnnotationTool.none;

    return Stack(
      children: [
        Positioned.fill(
          child: _buildComparisonGrid(palette),
        ),
        // Warstwa rysika i wskaźnika laserowego
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !drawingEnabled,
            child: Listener(
              key: const Key('classroom_annotation_surface'),
              behavior: HitTestBehavior.translucent,
              onPointerDown: (e) => _onAnnotationPointerDown(e.localPosition),
              onPointerMove: (e) => _onAnnotationPointerMove(e.localPosition),
              onPointerUp: (_) => _onAnnotationPointerUp(),
              onPointerCancel: (_) => _onAnnotationPointerUp(),
              child: CustomPaint(
                painter: _ClassroomAnnotationPainter(
                  strokes: _strokes,
                  currentStroke: _currentStroke,
                  laserPosition: _laserPosition,
                  laserTrail: _laserTrail,
                ),
                size: Size.infinite,
              ),
            ),
          ),
        ),
        // HUD bufora klawiatury
        if (_keyboardBuffer.isNotEmpty)
          Positioned(
            right: 20,
            top: 16,
            child: Container(
              key: const Key('classroom_keyboard_hud'),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: palette.accent,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.onAccent, width: 2),
              ),
              child: Text(
                'KOD: $_keyboardBuffer',
                style: AppTypography.headlineSmall.copyWith(
                  color: palette.onAccent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildComparisonGrid(_ProjectorPalette palette) {
    if (_selectedSigns.isEmpty) {
      return Center(
        child: Text(
          T.t('Brak znaków do wyświetlenia.'),
          style: AppTypography.titleLarge.copyWith(color: palette.textPrimary),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final int count = _selectedSigns.length;
        final bool useRow = constraints.maxWidth >= 720 || count <= 2;

        if (useRow) {
          return Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < count; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(
                    child: _SignComparisonColumn(
                      key: Key('classroom_sign_slot_$i'),
                      slotIndex: i,
                      sign: _selectedSigns[i],
                      isActive: i == _activeSlotIndex,
                      totalColumns: count,
                      availableWidth:
                          (constraints.maxWidth - 28 - (count - 1) * 12) / count,
                      palette: palette,
                      languageIndex: _languageIndex,
                      reduceMotion: _reduceMotion,
                      onSelectSlot: () {
                        setState(() => _activeSlotIndex = i);
                      },
                      onChangeSign: () => _openSignPickerForSlot(i),
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        // Na węższych ekranach układ pionowy z przewijaniem
        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: count,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, i) => _SignComparisonColumn(
            key: Key('classroom_sign_slot_$i'),
            slotIndex: i,
            sign: _selectedSigns[i],
            isActive: i == _activeSlotIndex,
            totalColumns: 1,
            availableWidth: constraints.maxWidth - 24,
            palette: palette,
            languageIndex: _languageIndex,
            reduceMotion: _reduceMotion,
            onSelectSlot: () {
              setState(() => _activeSlotIndex = i);
            },
            onChangeSign: () => _openSignPickerForSlot(i),
          ),
        );
      },
    );
  }

  Widget _buildBottomToolbar(_ProjectorPalette palette) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: palette.toolbarBackground,
        border: Border(
          top: BorderSide(color: palette.border, width: 2),
        ),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          // Narzędzia wskaźnika i rysika
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _ToolButton(
                buttonKey: const Key('classroom_tool_none'),
                icon: Icons.touch_app_rounded,
                label: T.t('Kursor'),
                selected: _activeTool == ClassroomAnnotationTool.none,
                palette: palette,
                onTap: () =>
                    setState(() => _activeTool = ClassroomAnnotationTool.none),
              ),
              _ToolButton(
                buttonKey: const Key('classroom_tool_laser'),
                icon: Icons.flare_rounded,
                label: T.t('Laser'),
                selected: _activeTool == ClassroomAnnotationTool.laser,
                palette: palette,
                onTap: () =>
                    setState(() => _activeTool = ClassroomAnnotationTool.laser),
              ),
              _ToolButton(
                buttonKey: const Key('classroom_tool_pen'),
                icon: Icons.draw_rounded,
                label: T.t('Flamaster'),
                selected: _activeTool == ClassroomAnnotationTool.pen,
                palette: palette,
                onTap: () =>
                    setState(() => _activeTool = ClassroomAnnotationTool.pen),
              ),
              _ToolButton(
                buttonKey: const Key('classroom_tool_arrow'),
                icon: Icons.north_east_rounded,
                label: T.t('Strzałka'),
                selected: _activeTool == ClassroomAnnotationTool.arrow,
                palette: palette,
                onTap: () =>
                    setState(() => _activeTool = ClassroomAnnotationTool.arrow),
              ),
              const SizedBox(width: 4),
              // Kolory flamastra
              for (final marker in ClassroomMarkerColor.values)
                Semantics(
                  button: true,
                  label: marker.labelPl,
                  child: InkWell(
                    key: Key('classroom_color_${marker.name}'),
                    onTap: () {
                      setState(() {
                        _markerColor = marker;
                        if (_activeTool == ClassroomAnnotationTool.none ||
                            _activeTool == ClassroomAnnotationTool.laser) {
                          _activeTool = ClassroomAnnotationTool.pen;
                        }
                      });
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: marker.color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _markerColor == marker
                              ? palette.textPrimary
                              : palette.border,
                          width: _markerColor == marker ? 3.5 : 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              IconButton(
                key: const Key('classroom_undo_stroke'),
                onPressed: _strokes.isEmpty ? null : _undoStroke,
                icon: Icon(
                  Icons.undo_rounded,
                  color: _strokes.isEmpty
                      ? palette.textSecondary.withValues(alpha: 0.4)
                      : palette.textPrimary,
                ),
                tooltip: T.t('Cofnij kreskę (Ctrl+Z)'),
              ),
              IconButton(
                key: const Key('classroom_clear_strokes'),
                onPressed: _strokes.isEmpty ? null : _clearStrokes,
                icon: Icon(
                  Icons.delete_sweep_rounded,
                  color: _strokes.isEmpty
                      ? palette.textSecondary.withValues(alpha: 0.4)
                      : palette.errorColor,
                ),
                tooltip: T.t('Wyczyść rysunki'),
              ),
            ],
          ),
          // Szybkie zestawy OSK
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final preset in _classroomPresets)
                ActionChip(
                  key: Key('classroom_preset_${preset.id}'),
                  label: Text(
                    preset.label,
                    style: AppTypography.labelMedium.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  backgroundColor: palette.cardBackground,
                  side: BorderSide(color: palette.border, width: 1.5),
                  onPressed: () => _applyPreset(preset),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  final Key buttonKey;
  final IconData icon;
  final String label;
  final bool selected;
  final _ProjectorPalette palette;
  final VoidCallback onTap;

  const _ToolButton({
    required this.buttonKey,
    required this.icon,
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ElevatedButton.icon(
        key: buttonKey,
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: selected ? palette.accent : palette.cardBackground,
          foregroundColor: selected ? palette.onAccent : palette.textPrimary,
          side: BorderSide(
            color: selected ? palette.accent : palette.border,
            width: 1.5,
          ),
          minimumSize: const Size(48, 42),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: Icon(icon, size: 18),
        label: Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _SignComparisonColumn extends StatelessWidget {
  final int slotIndex;
  final RoadSignModel sign;
  final bool isActive;
  final int totalColumns;
  final double availableWidth;
  final _ProjectorPalette palette;
  final int languageIndex;
  final bool reduceMotion;
  final VoidCallback onSelectSlot;
  final VoidCallback onChangeSign;

  const _SignComparisonColumn({
    super.key,
    required this.slotIndex,
    required this.sign,
    required this.isActive,
    required this.totalColumns,
    required this.availableWidth,
    required this.palette,
    required this.languageIndex,
    required this.reduceMotion,
    required this.onSelectSlot,
    required this.onChangeSign,
  });

  @override
  Widget build(BuildContext context) {
    final RoadSignWordInsight insight = getWordInsightForSign(sign);
    final double badgeSize = totalColumns == 1
        ? math.min(220.0, availableWidth * 0.34).clamp(120.0, 220.0)
        : totalColumns == 2
            ? math.min(180.0, availableWidth * 0.45).clamp(110.0, 180.0)
            : math.min(140.0, availableWidth * 0.55).clamp(92.0, 140.0);

    final String meaningText = insight.meaningSummary.isNotEmpty
        ? insight.meaningSummary
        : sign.getLocalizedName(languageIndex);
    final String appliesToText = _deriveAppliesTo(sign);
    final String penaltyText = _derivePenaltyText(sign);
    final String wordTrapText = _deriveWordTrapText(sign, insight);

    return AnimatedContainer(
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: palette.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive ? palette.accent : palette.border,
          width: isActive ? 3.5 : 2.0,
        ),
      ),
      child: InkWell(
        onTap: onSelectSlot,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Nagłówek slotu + przycisk zmiany znaku
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isActive ? palette.accent : palette.surfaceElevated,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: palette.border),
                        ),
                        child: Text(
                          'SLOT ${slotIndex + 1} • ${sign.code}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelLarge.copyWith(
                            color: isActive ? palette.onAccent : palette.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    TextButton.icon(
                      key: Key('classroom_change_sign_$slotIndex'),
                      onPressed: onChangeSign,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(48, 36),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: Icon(
                        Icons.swap_horiz_rounded,
                        size: 18,
                        color: palette.accent,
                      ),
                      label: Text(
                        T.t('Zmień'),
                        style: AppTypography.labelLarge.copyWith(
                          color: palette.accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Center(
                  child: RoadSignBadge(
                    code: sign.code,
                    category: sign.category,
                    svgOrIconType: sign.svgOrIconType,
                    imageUrl: sign.imageUrl,
                    officialAssetPath: sign.officialAssetPath,
                    size: badgeSize,
                    showCodeLabel: true,
                    interactiveZoomOnTap: true,
                    signName: sign.getLocalizedName(languageIndex),
                    legalRule: sign.legalRule,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  sign.getLocalizedName(languageIndex),
                  textAlign: TextAlign.center,
                  style: (totalColumns <= 2
                          ? AppTypography.headlineSmall
                          : AppTypography.titleMedium)
                      .copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                _ComparisonDetailCard(
                  icon: Icons.info_outline_rounded,
                  title: T.t('Co oznacza?'),
                  body: meaningText,
                  accentColor: palette.accent,
                  palette: palette,
                  compact: totalColumns >= 3,
                ),
                const SizedBox(height: 8),
                _ComparisonDetailCard(
                  icon: Icons.groups_rounded,
                  title: T.t('Kogo dotyczy?'),
                  body: appliesToText,
                  accentColor: palette.infoColor,
                  palette: palette,
                  compact: totalColumns >= 3,
                ),
                const SizedBox(height: 8),
                _ComparisonDetailCard(
                  icon: Icons.gavel_rounded,
                  title: T.t('Co grozi za złamanie?'),
                  body: penaltyText,
                  accentColor: palette.errorColor,
                  palette: palette,
                  compact: totalColumns >= 3,
                ),
                const SizedBox(height: 8),
                _ComparisonDetailCard(
                  icon: Icons.warning_amber_rounded,
                  title: T.t('Jaki jest haczyk w WORD?'),
                  body: wordTrapText,
                  accentColor: palette.warningColor,
                  palette: palette,
                  compact: totalColumns >= 3,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _deriveAppliesTo(RoadSignModel sign) {
    final String haystack =
        '${sign.namePl} ${sign.descriptionPl} ${sign.legalRule}'.toLowerCase();
    if (haystack.contains('pieszych') || haystack.contains('pieszy')) {
      return 'Wszystkich kierujących pojazdami oraz pieszych w obrębie znaku.';
    }
    if (haystack.contains('rower')) {
      return 'Kierujących rowerami oraz kierujących pojazdami silnikowymi przecinającymi drogę dla rowerów.';
    }
    if (haystack.contains('ciężarow') || haystack.contains('3,5 t')) {
      return 'Kierujących samochodami ciężarowymi i zespołami pojazdów (zgodnie z podaną masą/parametrem).';
    }
    if (haystack.contains('postój') || haystack.contains('zatrzymyw')) {
      return 'Wszystkich kierujących pojazdami na wskazanej stronie drogi (także po zmroku).';
    }
    return switch (sign.category.trim().toLowerCase()) {
      'prohibition' => 'Wszystkich kierujących pojazdami w zakresie obowiązywania znaku (aż do odwołania lub najbliższego skrzyżowania).',
      'mandatory' => 'Wszystkich kierujących pojazdami, zobowiązując do określonego kierunku lub zachowania.',
      'warning' => 'Wszystkich uczestników ruchu — nakazuje zachowanie szczególnej ostrożności.',
      _ => 'Wszystkich kierujących pojazdami poruszających się drogą objętą oznakowaniem.',
    };
  }

  static String _derivePenaltyText(RoadSignModel sign) {
    if (sign.penaltyInfoPl.trim().isNotEmpty) {
      return sign.penaltyInfoPl.trim();
    }
    final String upper = sign.code.trim().toUpperCase();
    if (upper == 'B-20') {
      return 'Mandat 300 zł i 8 pkt karnych (niezatrzymanie przed STOP); na egzaminie WORD — natychmiastowe przerwanie egzaminu!';
    }
    if (upper.startsWith('B-35') ||
        upper.startsWith('B-36') ||
        upper.startsWith('B-37') ||
        upper.startsWith('B-38')) {
      return 'Mandat 100 zł i 1 pkt karny (postój/zatrzymanie w miejscu zakazu) + możliwe odholowanie pojazdu na koszt właściciela.';
    }
    return switch (sign.category.trim().toLowerCase()) {
      'prohibition' =>
        'Niestosowanie się do znaku zakazu: mandat od 100 do 500 zł i punkty karne (wg Taryfikatora 2026); na WORD błąd krytyczny.',
      'mandatory' =>
        'Niestosowanie się do znaku nakazu: mandat 250 zł i 5 pkt karnych (wg Taryfikatora 2026).',
      _ =>
        'Niezachowanie wymaganej ostrożności lub ustąpienia pierwszeństwa: mandat i punkty karne wg Taryfikatora 2026; na WORD ryzyko przerwania egzaminu.',
    };
  }

  static String _deriveWordTrapText(
    RoadSignModel sign,
    RoadSignWordInsight insight,
  ) {
    if (sign.wordTrapNotePl.trim().isNotEmpty) {
      return sign.wordTrapNotePl.trim();
    }
    if (insight.trapHighlight != null && insight.trapHighlight!.isNotEmpty) {
      return insight.trapHighlight!;
    }
    if (sign.legalRule.trim().isNotEmpty) {
      return sign.legalRule.trim();
    }
    return 'Zwróć uwagę na dokładny zakres obowiązywania znaku (np. do najbliższego skrzyżowania lub strefy).';
  }
}

class _ComparisonDetailCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final Color accentColor;
  final _ProjectorPalette palette;
  final bool compact;

  const _ComparisonDetailCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.accentColor,
    required this.palette,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 10 : 12),
      decoration: BoxDecoration(
        color: palette.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.6), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.labelLarge.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            body,
            style: (compact ? AppTypography.bodySmall : AppTypography.bodyMedium)
                .copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w600,
              height: 1.38,
            ),
          ),
        ],
      ),
    );
  }
}

class _SignPickerDialog extends StatefulWidget {
  final List<RoadSignModel> allSigns;
  final int languageIndex;
  final ProjectorContrastMode contrastMode;

  const _SignPickerDialog({
    required this.allSigns,
    required this.languageIndex,
    required this.contrastMode,
  });

  @override
  State<_SignPickerDialog> createState() => _SignPickerDialogState();
}

class _SignPickerDialogState extends State<_SignPickerDialog> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _ProjectorPalette.fromMode(
      widget.contrastMode,
      context.appColors,
    );
    final List<RoadSignModel> filtered = searchRoadSigns(
      widget.allSigns,
      query: _query,
      languageIndex: widget.languageIndex,
    );

    return AlertDialog(
      backgroundColor: palette.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: palette.border, width: 2),
      ),
      title: Text(
        T.t('Wybierz znak na tablicę'),
        style: AppTypography.titleLarge.copyWith(
          color: palette.textPrimary,
          fontWeight: FontWeight.w800,
        ),
      ),
      content: SizedBox(
        width: 520,
        height: 440,
        child: Column(
          children: [
            TextField(
              key: const Key('classroom_picker_search'),
              controller: _searchController,
              autofocus: true,
              onChanged: (v) => setState(() => _query = v),
              style: AppTypography.bodyLarge.copyWith(color: palette.textPrimary),
              decoration: InputDecoration(
                hintText: T.t('Szukaj po kodzie (np. B-36) lub nazwie...'),
                hintStyle:
                    AppTypography.bodyMedium.copyWith(color: palette.textSecondary),
                prefixIcon: Icon(Icons.search_rounded, color: palette.accent),
                filled: true,
                fillColor: palette.surfaceElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: palette.border),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, __) => Divider(color: palette.border),
                itemBuilder: (context, index) {
                  final sign = filtered[index];
                  return ListTile(
                    leading: RoadSignBadge(
                      code: sign.code,
                      category: sign.category,
                      svgOrIconType: sign.svgOrIconType,
                      imageUrl: sign.imageUrl,
                      officialAssetPath: sign.officialAssetPath,
                      size: 46,
                      showCodeLabel: false,
                    ),
                    title: Text(
                      '${sign.code} • ${sign.getLocalizedName(widget.languageIndex)}',
                      style: AppTypography.titleSmall.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      sign.descriptionPl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    onTap: () => Navigator.of(context).pop(sign),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(T.t('Anuluj')),
        ),
      ],
    );
  }
}

class _ClassroomAnnotationPainter extends CustomPainter {
  final List<ClassroomStroke> strokes;
  final ClassroomStroke? currentStroke;
  final Offset? laserPosition;
  final List<Offset> laserTrail;

  const _ClassroomAnnotationPainter({
    required this.strokes,
    required this.currentStroke,
    required this.laserPosition,
    required this.laserTrail,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      _drawStroke(canvas, stroke);
    }
    if (currentStroke != null) {
      _drawStroke(canvas, currentStroke!);
    }

    // Smuga wskaźnika laserowego
    if (laserTrail.length > 1) {
      for (int i = 1; i < laserTrail.length; i++) {
        final double t = i / laserTrail.length;
        final paint = Paint()
          ..color = const Color(0xFFEF4444).withValues(alpha: t * 0.55)
          ..strokeWidth = 6.0 * t
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(laserTrail[i - 1], laserTrail[i], paint);
      }
    }

    // Punkt laserowy
    if (laserPosition != null) {
      final glowPaint = Paint()
        ..color = const Color(0xFFEF4444).withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
      canvas.drawCircle(laserPosition!, 16, glowPaint);

      final corePaint = Paint()..color = const Color(0xFFFF1E1E);
      canvas.drawCircle(laserPosition!, 7, corePaint);

      final centerDot = Paint()..color = Colors.white;
      canvas.drawCircle(laserPosition!, 2.5, centerDot);
    }
  }

  void _drawStroke(Canvas canvas, ClassroomStroke stroke) {
    if (stroke.points.isEmpty) return;

    final paint = Paint()
      ..color = stroke.color
      ..strokeWidth = stroke.strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (stroke.isArrow && stroke.points.length >= 2) {
      final Offset start = stroke.points.first;
      final Offset end = stroke.points.last;
      canvas.drawLine(start, end, paint);

      final double angle = math.atan2(end.dy - start.dy, end.dx - start.dx);
      const double headLen = 20.0;
      const double headAngle = 0.45;
      final Offset p1 = Offset(
        end.dx - headLen * math.cos(angle - headAngle),
        end.dy - headLen * math.sin(angle - headAngle),
      );
      final Offset p2 = Offset(
        end.dx - headLen * math.cos(angle + headAngle),
        end.dy - headLen * math.sin(angle + headAngle),
      );
      final Path headPath = Path()
        ..moveTo(p1.dx, p1.dy)
        ..lineTo(end.dx, end.dy)
        ..lineTo(p2.dx, p2.dy);
      canvas.drawPath(headPath, paint);
      return;
    }

    if (stroke.points.length == 1) {
      canvas.drawCircle(
        stroke.points.first,
        stroke.strokeWidth / 2,
        paint..style = PaintingStyle.fill,
      );
      return;
    }

    final Path path = Path()
      ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
    for (int i = 1; i < stroke.points.length; i++) {
      path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ClassroomAnnotationPainter oldDelegate) {
    return oldDelegate.strokes != strokes ||
        oldDelegate.currentStroke != currentStroke ||
        oldDelegate.laserPosition != laserPosition ||
        oldDelegate.laserTrail.length != laserTrail.length;
  }
}

@immutable
class _ProjectorPalette {
  final Color background;
  final Color toolbarBackground;
  final Color cardBackground;
  final Color surfaceElevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color onAccent;
  final Color infoColor;
  final Color errorColor;
  final Color warningColor;

  const _ProjectorPalette({
    required this.background,
    required this.toolbarBackground,
    required this.cardBackground,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.onAccent,
    required this.infoColor,
    required this.errorColor,
    required this.warningColor,
  });

  factory _ProjectorPalette.fromMode(
    ProjectorContrastMode mode,
    AppColorExtension appColors,
  ) {
    if (mode == ProjectorContrastMode.highContrastDark) {
      return const _ProjectorPalette(
        background: Color(0xFF000000),
        toolbarBackground: Color(0xFF0A0F1A),
        cardBackground: Color(0xFF111827),
        surfaceElevated: Color(0xFF1E293B),
        border: Color(0xFF38BDF8),
        textPrimary: Color(0xFFFFFFFF),
        textSecondary: Color(0xFFE2E8F0),
        accent: Color(0xFFFACC15),
        onAccent: Color(0xFF000000),
        infoColor: Color(0xFF38BDF8),
        errorColor: Color(0xFFF87171),
        warningColor: Color(0xFFFBBF24),
      );
    }
    return _ProjectorPalette(
      background: const Color(0xFFFFFFFF),
      toolbarBackground: const Color(0xFFF1F5F9),
      cardBackground: const Color(0xFFFFFFFF),
      surfaceElevated: const Color(0xFFF8FAFC),
      border: const Color(0xFF0F172A),
      textPrimary: const Color(0xFF000000),
      textSecondary: const Color(0xFF334155),
      accent: appColors.primary,
      onAccent: const Color(0xFFFFFFFF),
      infoColor: const Color(0xFF0369A1),
      errorColor: const Color(0xFFB91C1C),
      warningColor: const Color(0xFFB45309),
    );
  }
}
