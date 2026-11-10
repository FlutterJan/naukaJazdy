import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/explanation_translator_service.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/spaced_repetition_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Temat pigułki wiedzy / szybkiej fiszki z bazy pytań.
enum FlashcardTopic {
  speedLimits,
  minimumDistances,
  dimensionsAndLoad,
  alcoholLimits,
  technicalInspections,
  exteriorLights;

  String get labelPl => switch (this) {
        FlashcardTopic.speedLimits => 'Prędkości',
        FlashcardTopic.minimumDistances => 'Odstępy',
        FlashcardTopic.dimensionsAndLoad => 'Wymiary i masa',
        FlashcardTopic.alcoholLimits => 'Alkohol',
        FlashcardTopic.technicalInspections => 'Badania techniczne',
        FlashcardTopic.exteriorLights => 'Światła',
      };

  IconData get icon => switch (this) {
        FlashcardTopic.speedLimits => Icons.speed_rounded,
        FlashcardTopic.minimumDistances => Icons.social_distance_rounded,
        FlashcardTopic.dimensionsAndLoad => Icons.straighten_rounded,
        FlashcardTopic.alcoholLimits => Icons.no_drinks_rounded,
        FlashcardTopic.technicalInspections => Icons.build_circle_outlined,
        FlashcardTopic.exteriorLights => Icons.light_mode_rounded,
      };
}

/// Pojedyncza fiszka utworzona z pytania bazowego zawierającego kluczowe wartości lub zasady.
@immutable
class QuickFlashcardItem {
  final QuestionModel question;
  final FlashcardTopic topic;
  final int relevanceScore;

  const QuickFlashcardItem({
    required this.question,
    required this.topic,
    required this.relevanceScore,
  });
}

final RegExp _numberUnitRegex = RegExp(
  r'\d+\s*(?:km/h|m\b|cm\b|mm\b|t\b|%|promil|mg/dm|lat|lata|rok|miesi)',
  caseSensitive: false,
);

/// Selekcjonuje z bazy pytań najważniejsze karty liczbowe i zasadnicze
/// (prędkości, odstępy, wymiary, stężenie alkoholu, badania techniczne, światła zewnętrzne),
/// przeplatając tematy w równomierną talię do szybkiej nauki w biegu.
List<QuickFlashcardItem> selectQuickFlashcards(
  Iterable<QuestionModel> source, {
  FlashcardTopic? topicFilter,
  int limit = 36,
}) {
  final Map<FlashcardTopic, List<QuickFlashcardItem>> buckets = {
    for (final t in FlashcardTopic.values) t: <QuickFlashcardItem>[],
  };

  for (final q in source) {
    final String qPl = (q.questionText['pl'] ?? '').toLowerCase();
    final String ansPl = (q.answers['pl'] ?? const <String>[])
        .join(' ')
        .toLowerCase();
    final String expPl = q.explanationPl.toLowerCase();
    final String text = '$qPl $ansPl $expPl';

    final FlashcardTopic? matchedTopic = _classifyFlashcardTopic(text, q);
    if (matchedTopic == null) continue;
    if (topicFilter != null && matchedTopic != topicFilter) continue;

    int score = 20;
    if (_numberUnitRegex.hasMatch(text)) score += 35;
    if (q.explanationPl.trim().isNotEmpty) score += 10;
    if (q.mediaType == MediaType.image) score += 6;
    if (q.mediaType == MediaType.none) score += 4;

    buckets[matchedTopic]!.add(
      QuickFlashcardItem(
        question: q,
        topic: matchedTopic,
        relevanceScore: score,
      ),
    );
  }

  for (final list in buckets.values) {
    list.sort((a, b) {
      final int cmp = b.relevanceScore.compareTo(a.relevanceScore);
      if (cmp != 0) return cmp;
      return a.question.id.compareTo(b.question.id);
    });
  }

  if (topicFilter != null) {
    final single = buckets[topicFilter]!;
    return single.take(limit).toList(growable: false);
  }

  // Równomierne przeplatanie (round-robin) tematów dla zróżnicowanej talii.
  final List<QuickFlashcardItem> interleaved = [];
  final Map<FlashcardTopic, int> cursors = {
    for (final t in FlashcardTopic.values) t: 0,
  };

  while (interleaved.length < limit) {
    bool addedAny = false;
    for (final topic in FlashcardTopic.values) {
      final list = buckets[topic]!;
      final idx = cursors[topic]!;
      if (idx < list.length) {
        interleaved.add(list[idx]);
        cursors[topic] = idx + 1;
        addedAny = true;
        if (interleaved.length >= limit) break;
      }
    }
    if (!addedAny) break;
  }

  return List<QuickFlashcardItem>.unmodifiable(interleaved);
}

FlashcardTopic? _classifyFlashcardTopic(String lowerText, QuestionModel q) {
  if (lowerText.contains('alkohol') ||
      lowerText.contains('promil') ||
      lowerText.contains('mg/dm')) {
    return FlashcardTopic.alcoholLimits;
  }
  if (lowerText.contains('okresow') && lowerText.contains('badan') ||
      lowerText.contains('badania techniczn') ||
      lowerText.contains('stacja kontroli') ||
      lowerText.contains('dowód rejestracyjny') && lowerText.contains('rok')) {
    return FlashcardTopic.technicalInspections;
  }
  if (lowerText.contains('km/h') ||
      lowerText.contains('dopuszczalna prędkość') ||
      lowerText.contains('prędkość dopuszczalna')) {
    return FlashcardTopic.speedLimits;
  }
  if (lowerText.contains('odstęp') ||
      (lowerText.contains('odległoś') &&
          (lowerText.contains('pojazdem') ||
              lowerText.contains('tune') ||
              lowerText.contains('kolumn'))) ||
      lowerText.contains('połowę prędkości')) {
    return FlashcardTopic.minimumDistances;
  }
  if (lowerText.contains('wystawać') ||
      lowerText.contains('szerokość') ||
      lowerText.contains('wysokość') ||
      lowerText.contains('długość pojazdu') ||
      (lowerText.contains('ładunek') && lowerText.contains('m'))) {
    return FlashcardTopic.dimensionsAndLoad;
  }
  if (lowerText.contains('światła mijania') ||
      lowerText.contains('światła drogowe') ||
      lowerText.contains('światła przeciwmgłowe') ||
      lowerText.contains('światła pozycyjne') ||
      lowerText.contains('światła do jazdy dziennej') ||
      q.thematicCategory.toLowerCase().contains('świateł')) {
    return FlashcardTopic.exteriorLights;
  }
  return null;
}

/// Ekran mikro-nauki „Szybkie Fiszki (Swipe Mode)” z obrotem 3D i aktualizacją SM-2.
class FlashcardsScreen extends ConsumerStatefulWidget {
  final List<QuickFlashcardItem>? overrideDeck;

  const FlashcardsScreen({
    super.key,
    this.overrideDeck,
  });

  @override
  ConsumerState<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends ConsumerState<FlashcardsScreen>
    with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  Object? _loadError;

  FlashcardTopic? _selectedTopic;
  List<QuickFlashcardItem> _activeDeck = const <QuickFlashcardItem>[];
  int _currentIndex = 0;
  bool _isFlipped = false;

  int _knownCount = 0;
  final List<QuickFlashcardItem> _repeatQueue = <QuickFlashcardItem>[];

  double _dragOffsetX = 0.0;
  String? _loadedDeckKey;

  @override
  void initState() {
    super.initState();
    if (QuestionRepository.instance.isInitialized &&
        ProgressRepository.instance.isInitialized) {
      _isLoading = false;
    } else {
      _initializeRepos();
    }
  }

  Future<void> _initializeRepos() async {
    try {
      await Future.wait([
        QuestionRepository.instance.ensureInitialized(),
        ProgressRepository.instance.ensureInitialized(),
      ]);
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = error;
      });
    }
  }

  void _ensureDeckLoaded(String licenseCode) {
    final String deckKey = '${licenseCode}_${_selectedTopic?.name ?? 'all'}';
    if (_loadedDeckKey == deckKey) return;
    _loadedDeckKey = deckKey;

    if (widget.overrideDeck != null) {
      _activeDeck = widget.overrideDeck!;
    } else {
      final allQuestions =
          QuestionRepository.instance.getAllQuestionsForLicense(licenseCode);
      _activeDeck = selectQuickFlashcards(
        allQuestions,
        topicFilter: _selectedTopic,
      );
    }
    _currentIndex = 0;
    _isFlipped = false;
    _knownCount = 0;
    _repeatQueue.clear();
    _dragOffsetX = 0.0;
  }

  void _handleBack() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      router?.go('/learn');
    }
  }

  void _flipCard() {
    HapticService.selectionClick();
    setState(() {
      _isFlipped = !_isFlipped;
    });
  }

  Future<void> _submitSwipeDecision({
    required bool isKnown,
    required String licenseCode,
  }) async {
    if (_currentIndex >= _activeDeck.length) return;
    final QuickFlashcardItem currentItem = _activeDeck[_currentIndex];

    if (isKnown) {
      HapticService.mediumImpact();
    } else {
      HapticService.heavyImpact();
    }

    setState(() {
      if (isKnown) {
        _knownCount++;
      } else {
        _repeatQueue.add(currentItem);
      }
      _currentIndex++;
      _isFlipped = false;
      _dragOffsetX = 0.0;
    });

    await SpacedRepetitionService.recordAnswer(
      licenseCode: licenseCode,
      questionId: currentItem.question.id,
      isCorrect: isKnown,
      quality: isKnown ? 5 : 1,
    );
    if (mounted) {
      try {
        ref.read(progressRevisionProvider.notifier).bump();
      } catch (_) {}
    }
  }

  void _restartWithRepeats() {
    HapticService.lightImpact();
    setState(() {
      _activeDeck = List<QuickFlashcardItem>.from(_repeatQueue);
      _repeatQueue.clear();
      _currentIndex = 0;
      _knownCount = 0;
      _isFlipped = false;
      _dragOffsetX = 0.0;
    });
  }

  void _resetFullDeck(String licenseCode) {
    HapticService.lightImpact();
    setState(() {
      _loadedDeckKey = null;
      _ensureDeckLoaded(licenseCode);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leading: _FlashcardBackButton(onPressed: _handleBack),
        ),
        body: Center(
          child: CircularProgressIndicator(color: colors.primary),
        ),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leading: _FlashcardBackButton(onPressed: _handleBack),
        ),
        body: Center(
          child: Text(
            '${T.t("Błąd ładowania pytania")}: $_loadError',
            style: AppTypography.bodyLarge.copyWith(color: colors.textSecondary),
          ),
        ),
      );
    }

    final settings = ref.watch(appSettingsProvider);
    T.syncFromLanguage(settings.language);
    final String licenseCode = settings.licenseCategory.code;
    final String langCode = settings.language.code;

    _ensureDeckLoaded(licenseCode);

    final bool finished = _currentIndex >= _activeDeck.length;
    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 600.0);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leadingWidth: 60,
        leading: _FlashcardBackButton(onPressed: _handleBack),
        titleSpacing: 4,
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              T.t('Szybkie Fiszki'),
              style: AppTypography.titleLarge.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              finished || _activeDeck.isEmpty
                  ? T.tf('Kat. {code} • Tryb Swipe', {'code': licenseCode})
                  : T.tf('Karta {current} / {total} • Kat. {code}', {
                      'current': _currentIndex + 1,
                      'total': _activeDeck.length,
                      'code': licenseCode,
                    }),
              style: AppTypography.labelSmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                child: Row(
                  children: [
                    _TopicChip(
                      label: T.t('Wszystkie'),
                      selected: _selectedTopic == null,
                      onTap: () {
                        HapticService.selectionClick();
                        setState(() {
                          _selectedTopic = null;
                          _loadedDeckKey = null;
                        });
                      },
                    ),
                    for (final topic in FlashcardTopic.values) ...[
                      const SizedBox(width: 8),
                      _TopicChip(
                        label: T.t(topic.labelPl),
                        selected: _selectedTopic == topic,
                        onTap: () {
                          HapticService.selectionClick();
                          setState(() {
                            _selectedTopic = topic;
                            _loadedDeckKey = null;
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: finished
                    ? _buildSummaryView(
                        colors: colors,
                        licenseCode: licenseCode,
                      )
                    : _buildActiveCardStage(
                        colors: colors,
                        item: _activeDeck[_currentIndex],
                        licenseCode: licenseCode,
                        langCode: langCode,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveCardStage({
    required AppColorExtension colors,
    required QuickFlashcardItem item,
    required String licenseCode,
    required String langCode,
  }) {
    final double swipeProgress = (_dragOffsetX / 110.0).clamp(-1.0, 1.0);
    final bool draggingRight = _dragOffsetX > 18;
    final bool draggingLeft = _dragOffsetX < -18;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: _activeDeck.isEmpty
                  ? 0.0
                  : ((_currentIndex + 1) / _activeDeck.length).clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: colors.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: GestureDetector(
              key: const Key('flashcard_swipe_area'),
              onHorizontalDragUpdate: (details) {
                setState(() {
                  _dragOffsetX += details.delta.dx;
                });
              },
              onHorizontalDragEnd: (details) {
                final double vx = details.velocity.pixelsPerSecond.dx;
                if (_dragOffsetX >= 90 || vx >= 450) {
                  _submitSwipeDecision(
                    isKnown: true,
                    licenseCode: licenseCode,
                  );
                } else if (_dragOffsetX <= -90 || vx <= -450) {
                  _submitSwipeDecision(
                    isKnown: false,
                    licenseCode: licenseCode,
                  );
                } else {
                  setState(() => _dragOffsetX = 0.0);
                }
              },
              child: Transform.translate(
                offset: Offset(_dragOffsetX, 0),
                child: Transform.rotate(
                  angle: _dragOffsetX * 0.0008,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      GestureDetector(
                        key: const Key('flashcard_flip_surface'),
                        onTap: _flipCard,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 420),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          layoutBuilder: (currentChild, previousChildren) {
                            return Stack(
                              fit: StackFit.expand,
                              children: <Widget>[
                                ...previousChildren,
                                if (currentChild != null) currentChild,
                              ],
                            );
                          },
                          transitionBuilder: (child, animation) {
                            return AnimatedBuilder(
                              animation: animation,
                              child: child,
                              builder: (context, animatedChild) {
                                final bool isIncoming =
                                    child.key == ValueKey<bool>(_isFlipped);
                                final double t = animation.value;
                                final double angle = isIncoming
                                    ? (1.0 - t) * math.pi
                                    : -(1.0 - t) * math.pi;
                                if (angle.abs() > math.pi / 2) {
                                  return const SizedBox.shrink();
                                }
                                final Matrix4 matrix = Matrix4.identity()
                                  ..setEntry(3, 2, 0.0012)
                                  ..rotateY(angle);
                                return Transform(
                                  transform: matrix,
                                  alignment: Alignment.center,
                                  child: animatedChild,
                                );
                              },
                            );
                          },
                          child: _isFlipped
                              ? _FlashcardBackFace(
                                  key: const ValueKey<bool>(true),
                                  item: item,
                                  languageCode: langCode,
                                )
                              : _FlashcardFrontFace(
                                  key: const ValueKey<bool>(false),
                                  item: item,
                                  languageCode: langCode,
                                ),
                        ),
                      ),
                      if (draggingRight || draggingLeft)
                        Positioned(
                          top: 18,
                          left: draggingRight ? 18 : null,
                          right: draggingLeft ? 18 : null,
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: swipeProgress.abs().clamp(0.25, 1.0),
                              child: Transform.rotate(
                                angle: draggingRight ? -0.12 : 0.12,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: draggingRight
                                        ? colors.successSurface
                                        : colors.errorSurface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: draggingRight
                                          ? colors.success
                                          : colors.error,
                                      width: 2,
                                    ),
                                  ),
                                  child: Text(
                                    draggingRight
                                        ? T.t('Umiem ✓')
                                        : T.t('Powtórz ✗'),
                                    style: AppTypography.titleSmall.copyWith(
                                      color: draggingRight
                                          ? colors.success
                                          : colors.error,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SafeArea(
            top: false,
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton(
                      key: const Key('flashcard_repeat_button'),
                      onPressed: () => _submitSwipeDecision(
                        isKnown: false,
                        licenseCode: licenseCode,
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: colors.errorSurface,
                        foregroundColor: colors.error,
                        side: BorderSide(
                          color: colors.error.withValues(alpha: 0.45),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        T.t('Powtórz ✗'),
                        style: AppTypography.labelLarge.copyWith(
                          color: colors.error,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: FilledButton(
                      key: const Key('flashcard_know_button'),
                      onPressed: () => _submitSwipeDecision(
                        isKnown: true,
                        licenseCode: licenseCode,
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.success,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        T.t('Umiem ✓'),
                        style: AppTypography.labelLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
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

  Widget _buildSummaryView({
    required AppColorExtension colors,
    required String licenseCode,
  }) {
    final int repeats = _repeatQueue.length;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: AppCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.style_rounded,
                size: 48,
                color: colors.primary,
              ),
              const SizedBox(height: 14),
              Text(
                T.t('Talia fiszek ukończona!'),
                textAlign: TextAlign.center,
                style: AppTypography.headlineSmall.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                T.t('Postęp został zapisany w algorytmie SM-2.'),
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _SummaryPill(
                    label: T.tf('Umiem ✓: {count}', {'count': _knownCount}),
                    color: colors.success,
                    background: colors.successSurface,
                  ),
                  const SizedBox(width: 10),
                  _SummaryPill(
                    label: T.tf('Powtórz ✗: {count}', {'count': repeats}),
                    color: colors.error,
                    background: colors.errorSurface,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (repeats > 0) ...[
                FilledButton(
                  key: const Key('flashcards_repeat_missed_button'),
                  onPressed: _restartWithRepeats,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    backgroundColor: colors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    T.tf('Powtórz słabsze karty ({count})', {'count': repeats}),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              OutlinedButton(
                onPressed: () => _resetFullDeck(licenseCode),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(T.t('Rozpocznij talię od nowa')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlashcardFrontFace extends StatelessWidget {
  final QuickFlashcardItem item;
  final String languageCode;

  const _FlashcardFrontFace({
    super.key,
    required this.item,
    required this.languageCode,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final QuestionModel q = item.question;

    return AppCard(
      key: const Key('flashcard_front_face'),
      padding: const EdgeInsets.all(20),
      backgroundColor: colors.card,
      borderColor: colors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(item.topic.icon, size: 15, color: colors.primary),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          T.t(item.topic.labelPl),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelSmall.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '#${q.id} • ${T.tf('{points} pkt', {'points': q.points})}',
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (q.mediaType == MediaType.image &&
                        q.mediaFileName.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: SizedBox(
                            height: 160,
                            width: double.infinity,
                            child: CachedNetworkImage(
                              imageUrl: ExamMediaViewer.resolvePhotoUrl(
                                q.mediaFileName,
                              ),
                              fit: BoxFit.contain,
                              placeholder: (_, __) => Container(
                                color: colors.surfaceElevated,
                                child: Icon(
                                  Icons.image_outlined,
                                  size: 40,
                                  color: colors.textSecondary,
                                ),
                              ),
                              errorWidget: (_, __, ___) => Container(
                                color: colors.surfaceElevated,
                                child: Icon(
                                  item.topic.icon,
                                  size: 48,
                                  color: colors.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      Container(
                        width: 64,
                        height: 64,
                        margin: const EdgeInsets.only(bottom: 18),
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          item.topic.icon,
                          size: 32,
                          color: colors.primary,
                        ),
                      ),
                    Text(
                      q.getQuestion(languageCode),
                      textAlign: TextAlign.center,
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.touch_app_rounded,
                size: 16,
                color: colors.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  T.t('Dotknij kartę, aby odwrócić'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FlashcardBackFace extends StatefulWidget {
  final QuickFlashcardItem item;
  final String languageCode;

  const _FlashcardBackFace({
    super.key,
    required this.item,
    required this.languageCode,
  });

  @override
  State<_FlashcardBackFace> createState() => _FlashcardBackFaceState();
}

class _FlashcardBackFaceState extends State<_FlashcardBackFace> {
  String? _translatedExplanation;

  @override
  void initState() {
    super.initState();
    _loadTranslationIfNeeded();
  }

  Future<void> _loadTranslationIfNeeded() async {
    final String expPl = widget.item.question.explanationPl;
    if (widget.languageCode == 'pl' || expPl.trim().isEmpty) return;
    final cached =
        ExplanationTranslatorService.getCached(expPl, widget.languageCode);
    if (cached != null) {
      _translatedExplanation = cached;
      return;
    }
    final translated = await ExplanationTranslatorService.translate(
      expPl,
      widget.languageCode,
    );
    if (!mounted) return;
    setState(() {
      _translatedExplanation = translated;
    });
  }

  String _resolveAnswerDisplay() {
    final q = widget.item.question;
    final raw = q.correctAnswer.trim();
    if (q.isYesNo) {
      return T.t(raw);
    }
    final int idx = switch (raw.toUpperCase()) {
      'A' => 0,
      'B' => 1,
      'C' => 2,
      _ => -1,
    };
    final answers = q.getAnswers(widget.languageCode);
    if (idx >= 0 && idx < answers.length && answers[idx].trim().isNotEmpty) {
      return '$raw: ${answers[idx]}';
    }
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final String expPl = widget.item.question.explanationPl;
    final String rationale = expPl.trim().isEmpty
        ? T.t('Zapamiętaj tę zasadę przed egzaminem teoretycznym WORD.')
        : (_translatedExplanation ?? expPl);

    return AppCard(
      key: const Key('flashcard_back_face'),
      padding: const EdgeInsets.all(20),
      backgroundColor: colors.successSurface,
      borderColor: colors.success.withValues(alpha: 0.45),
      borderWidth: 1.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.success.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  T.t('POPRAWNA ODPOWIEDŹ'),
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.success,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '#${widget.item.question.id}',
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _resolveAnswerDisplay(),
                    style: AppTypography.titleLarge.copyWith(
                      color: colors.success,
                      fontWeight: FontWeight.w800,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Divider(
                    height: 1,
                    color: colors.success.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    T.t('Uzasadnienie'),
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    rationale,
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textPrimary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            T.t('← Powtórz   •   Umiem →'),
            textAlign: TextAlign.center,
            style: AppTypography.labelSmall.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TopicChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: colors.primary.withValues(alpha: 0.14),
      backgroundColor: colors.surfaceElevated,
      side: BorderSide(
        color: selected ? colors.primary : colors.border,
      ),
      labelStyle: AppTypography.labelMedium.copyWith(
        color: selected ? colors.primary : colors.textSecondary,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      showCheckmark: false,
    );
  }
}

class _SummaryPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;

  const _SummaryPill({
    required this.label,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTypography.labelMedium.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _FlashcardBackButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _FlashcardBackButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Center(
      child: Material(
        color: colors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.border),
        ),
        child: InkWell(
          onTap: onPressed,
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
    );
  }
}
