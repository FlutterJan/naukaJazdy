import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/explanation_translator_service.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/spaced_repetition_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/knowledge/services/legal_article_citation_resolver.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_sync_service.dart';
import 'package:nauka_jazdy/features/signs/services/question_sign_linker_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Temat pigułki wiedzy / szybkiej fiszki z bazy pytań.
enum FlashcardTopic {
  speedLimits,
  minimumDistances,
  dimensionsAndLoad,
  alcoholLimits,
  technicalInspections,
  exteriorLights,
  roadSigns,
  intersections;

  String get labelPl => switch (this) {
        FlashcardTopic.speedLimits => 'Prędkości',
        FlashcardTopic.minimumDistances => 'Odstępy',
        FlashcardTopic.dimensionsAndLoad => 'Wymiary i masa',
        FlashcardTopic.alcoholLimits => 'Alkohol',
        FlashcardTopic.technicalInspections => 'Badania techniczne',
        FlashcardTopic.exteriorLights => 'Światła',
        FlashcardTopic.roadSigns => 'Znaki drogowe',
        FlashcardTopic.intersections => 'Skrzyżowania',
      };

  IconData get icon => switch (this) {
        FlashcardTopic.speedLimits => Icons.speed_rounded,
        FlashcardTopic.minimumDistances => Icons.social_distance_rounded,
        FlashcardTopic.dimensionsAndLoad => Icons.straighten_rounded,
        FlashcardTopic.alcoholLimits => Icons.no_drinks_rounded,
        FlashcardTopic.technicalInspections => Icons.build_circle_outlined,
        FlashcardTopic.exteriorLights => Icons.light_mode_rounded,
        FlashcardTopic.roadSigns => Icons.traffic_rounded,
        FlashcardTopic.intersections => Icons.alt_route_rounded,
      };
}

/// 3-stopniowy poziom opanowania fiszki (Leitner / SM-2).
enum FlashcardMasteryLevel {
  dontRemember,
  rememberPartial,
  mastered;

  String get labelPl => switch (this) {
        FlashcardMasteryLevel.dontRemember =>
          '🔴 Nie pamiętam – powtórz za chwilę',
        FlashcardMasteryLevel.rememberPartial =>
          '🟡 Kojarzę – powtórz jutro',
        FlashcardMasteryLevel.mastered => '🟢 Umiem na 100%',
      };

  String get shortLabelPl => switch (this) {
        FlashcardMasteryLevel.dontRemember => '🔴 Za chwilę',
        FlashcardMasteryLevel.rememberPartial => '🟡 Jutro',
        FlashcardMasteryLevel.mastered => '🟢 Umiem 100%',
      };

  int get sm2Quality => switch (this) {
        FlashcardMasteryLevel.dontRemember => 1,
        FlashcardMasteryLevel.rememberPartial => 3,
        FlashcardMasteryLevel.mastered => 5,
      };

  int get leitnerBox => switch (this) {
        FlashcardMasteryLevel.dontRemember => 1,
        FlashcardMasteryLevel.rememberPartial => 2,
        FlashcardMasteryLevel.mastered => 3,
      };

  bool get isCorrectForSm2 => this != FlashcardMasteryLevel.dontRemember;

  static FlashcardMasteryLevel fromName(String? raw) {
    return FlashcardMasteryLevel.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => FlashcardMasteryLevel.dontRemember,
    );
  }
}

/// Trwały wpis postępu pojedynczej fiszki w algorytmie Leitner / SM-2.
@immutable
class FlashcardProgressEntry {
  final int questionId;
  final FlashcardMasteryLevel level;
  final int leitnerBox;
  final DateTime nextReviewAt;
  final int updatedAtMs;

  const FlashcardProgressEntry({
    required this.questionId,
    required this.level,
    required this.leitnerBox,
    required this.nextReviewAt,
    required this.updatedAtMs,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'questionId': questionId,
        'level': level.name,
        'leitnerBox': leitnerBox,
        'nextReviewAt': nextReviewAt.toIso8601String(),
        'updatedAtMs': updatedAtMs,
      };

  factory FlashcardProgressEntry.fromJson(Map<String, dynamic> json) {
    final FlashcardMasteryLevel parsedLevel =
        FlashcardMasteryLevel.fromName(json['level'] as String?);
    return FlashcardProgressEntry(
      questionId: (json['questionId'] as num?)?.toInt() ?? 0,
      level: parsedLevel,
      leitnerBox: (json['leitnerBox'] as num?)?.toInt() ?? parsedLevel.leitnerBox,
      nextReviewAt: DateTime.tryParse(json['nextReviewAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Serwis trwałego zapisu postępów fiszek w [SharedPreferences]
/// oraz synchronizacji z [OskCloudSyncService].
abstract final class FlashcardProgressStore {
  static String _storageKey(String licenseCode) =>
      'flashcard_mastery_progress_v1_${licenseCode.trim().toUpperCase()}';

  static Map<int, FlashcardProgressEntry> loadAll({
    required SharedPreferences? prefs,
    required String licenseCode,
  }) {
    if (prefs == null) return <int, FlashcardProgressEntry>{};
    final String? raw = prefs.getString(_storageKey(licenseCode));
    if (raw == null || raw.trim().isEmpty) {
      return <int, FlashcardProgressEntry>{};
    }
    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return <int, FlashcardProgressEntry>{};
      }
      final Map<int, FlashcardProgressEntry> result =
          <int, FlashcardProgressEntry>{};
      for (final MapEntry<String, dynamic> entry in decoded.entries) {
        final int? id = int.tryParse(entry.key);
        if (id == null || entry.value is! Map<String, dynamic>) continue;
        result[id] = FlashcardProgressEntry.fromJson(
          entry.value as Map<String, dynamic>,
        );
      }
      return result;
    } catch (_) {
      return <int, FlashcardProgressEntry>{};
    }
  }

  static Future<FlashcardProgressEntry> saveDecision({
    required SharedPreferences? prefs,
    required String licenseCode,
    required int questionId,
    required FlashcardMasteryLevel level,
    DateTime? now,
    OskCloudSyncService? cloudSyncService,
    ProgressRepository? progressRepo,
  }) async {
    final DateTime timestamp = now ?? DateTime.now();
    if (progressRepo == null && prefs != null) {
      await ProgressRepository.instance.ensureInitialized(prefs: prefs);
    }

    final SpacedRepetitionState sm2State =
        await SpacedRepetitionService.instance.recordAnswer(
      licenseCode: licenseCode,
      questionId: questionId,
      isCorrect: level.isCorrectForSm2,
      progressRepo: progressRepo,
      answeredAt: timestamp,
      quality: level.sm2Quality,
    );

    final FlashcardProgressEntry entry = FlashcardProgressEntry(
      questionId: questionId,
      level: level,
      leitnerBox: level.leitnerBox,
      nextReviewAt: sm2State.nextReviewDate,
      updatedAtMs: timestamp.millisecondsSinceEpoch,
    );

    if (prefs != null) {
      final Map<int, FlashcardProgressEntry> current = loadAll(
        prefs: prefs,
        licenseCode: licenseCode,
      );
      current[questionId] = entry;
      final Map<String, dynamic> serialized = <String, dynamic>{
        for (final MapEntry<int, FlashcardProgressEntry> item
            in current.entries)
          item.key.toString(): item.value.toJson(),
      };
      await prefs.setString(_storageKey(licenseCode), jsonEncode(serialized));
    }

    final OskCloudSyncService sync =
        cloudSyncService ?? OskCloudSyncService.instance;
    sync.recordLocalQuestionProgress(
      OskSyncedQuestionRecord(
        questionId: questionId,
        status: level.isCorrectForSm2
            ? QuestionStatus.correct
            : QuestionStatus.wrong,
        isMastered: level == FlashcardMasteryLevel.mastered,
        mistakeCount: level == FlashcardMasteryLevel.dontRemember ? 1 : 0,
        updatedAtMs: entry.updatedAtMs,
      ),
    );
    unawaited(
      sync.syncNow().catchError((_) => sync.buildLocalSnapshot()),
    );

    return entry;
  }
}

/// Pojedyncza fiszka utworzona z pytania bazowego zawierającego kluczowe wartości,
/// powiązany znak drogowy SVG 1:1, podstawę prawną PoRD 2026 oraz pułapkę WORD.
@immutable
class QuickFlashcardItem {
  final QuestionModel question;
  final FlashcardTopic topic;
  final int relevanceScore;
  final List<RoadSignModel> relatedSigns;
  final LegalCitation? legalCitation;
  final String? wordTrapPl;

  const QuickFlashcardItem({
    required this.question,
    required this.topic,
    required this.relevanceScore,
    this.relatedSigns = const <RoadSignModel>[],
    this.legalCitation,
    this.wordTrapPl,
  });

  LegalCitation get effectiveLegalCitation =>
      legalCitation ??
      LegalArticleCitationResolver.instance.resolveForQuestion(
        question,
        detectedSignCodes: relatedSigns.map((s) => s.code).toList(),
      );

  String get effectiveWordTrapPl =>
      (wordTrapPl != null && wordTrapPl!.trim().isNotEmpty)
          ? wordTrapPl!
          : resolveFlashcardWordTrapPl(
              question: question,
              topic: topic,
              relatedSigns: relatedSigns,
            );
}

final RegExp _numberUnitRegex = RegExp(
  r'\d+\s*(?:km/h|m\b|cm\b|mm\b|t\b|%|promil|mg/dm|lat|lata|rok|miesi)',
  caseSensitive: false,
);

/// Weryfikuje zgodność pytania fiszkowego ze stanem prawnym PoRD 2026
/// (brak przestarzałych norm sprzed nowelizacji 2021–2026).
bool isFlashcardLegallyValid2026(QuestionModel q) {
  final String combined =
      '${q.questionText['pl'] ?? ''} ${q.explanationPl}'.toLowerCase();
  // Odrzucamy ewentualne relikty nocnego limitu 60 km/h w obszarze zabudowanym.
  if (combined.contains('60 km/h') &&
      (combined.contains('23:00') || combined.contains('w godzinach nocnych'))) {
    return false;
  }
  return true;
}

/// Zwraca precyzyjną pułapkę egzaminacyjną WORD zgodną z PoRD 2026.
String resolveFlashcardWordTrapPl({
  required QuestionModel question,
  required FlashcardTopic topic,
  List<RoadSignModel> relatedSigns = const <RoadSignModel>[],
}) {
  for (final RoadSignModel sign in relatedSigns) {
    if (sign.wordTrapNotePl.trim().isNotEmpty) {
      return '${sign.code}: ${sign.wordTrapNotePl.trim()}';
    }
  }
  final String lower =
      '${question.questionText['pl'] ?? ''} ${question.explanationPl}'
          .toLowerCase();

  if (lower.contains('stref') && lower.contains('zamieszkan')) {
    return 'W strefie zamieszkania (D-40) limit to 20 km/h, pieszy ma pierwszeństwo na całej szerokości drogi, a parkować wolno tylko w wyznaczonych miejscach.';
  }
  if (lower.contains('przejści') && lower.contains('piesz')) {
    return 'Pieszy wchodzący na przejście ma pierwszeństwo przed pojazdem (Art. 13 ust. 1a PoRD); wyprzedzanie na i bezpośrednio przed przejściem bez sygnalizacji jest zabronione.';
  }
  if (lower.contains('rondo') || lower.contains('okrężn')) {
    return 'Na skrzyżowaniu o ruchu okrężnym bez znaku A-7 obowiązuje zasada prawej ręki (pierwszeństwo ma wjeżdżający), a kierunkowskaz prawy włącza się przy zjeździe.';
  }
  return switch (topic) {
    FlashcardTopic.speedLimits =>
      'W obszarze zabudowanym przez całą dobę obowiązuje 50 km/h (brak podziału dzień/noc), chyba że znaki B-33 lub strefa zamieszkania stanowią inaczej.',
    FlashcardTopic.minimumDistances =>
      'Na autostradzie i drodze ekspresowej minimalny odstęp w metrach to połowa prędkości w km/h (np. 120 km/h → 60 m), a w tunelu > 500 m min. 50 m (lub 5 m przy zatrzymaniu).',
    FlashcardTopic.dimensionsAndLoad =>
      'Ładunek wystający z tyłu powyżej 0,5 m wymaga czerwonej chorągiewki lub tarczy, a z przodu może wystawać maks. 0,5 m od przedniej płaszczyzny i 1,5 m od siedzenia kierującego.',
    FlashcardTopic.alcoholLimits =>
      '0,2‰–0,5‰ (0,1–0,25 mg/dm³) to stan po użyciu alkoholu (wykroczenie), a powyżej 0,5‰ to stan nietrzeźwości (przestępstwo z Art. 178a KK).',
    FlashcardTopic.technicalInspections =>
      'Nowe auto osobowe przechodzi badanie w schemacie 3–2–1 lat (pierwsze przed upływem 3 lat, kolejne po 2 latach, potem co rok); instalacja LPG wymusza coroczne badanie od razu.',
    FlashcardTopic.exteriorLights =>
      'Światła do jazdy dziennej (DRL) nie oświetlają tyłu pojazdu i nie wolno ich używać w tunelu ani przy zmniejszonej przejrzystości powietrza (mgła, ulewa).',
    FlashcardTopic.roadSigns =>
      'Znaki zakazu obowiązują od miejsca ustawienia do najbliższego skrzyżowania (chyba że strefa B-43/B-44) — wyjątkiem jest np. B-33 w obrębie tablicy miejscowości D-42.',
    FlashcardTopic.intersections =>
      'Gdy tabliczka T-6a pokazuje łamane pierwszeństwo, zjazd z drogi z pierwszeństwem wymaga kierunkowskazu, a jazda wzdłuż jej łamanego przebiegu jest zmianą kierunku jazdy.',
  };
}

/// Selekcjonuje z bazy pytań najważniejsze karty liczbowe i zasadnicze
/// (prędkości, odstępy, wymiary, stężenie alkoholu, badania techniczne, światła zewnętrzne,
/// znaki drogowe oraz skrzyżowania), przeplatając tematy w równomierną talię.
List<QuickFlashcardItem> selectQuickFlashcards(
  Iterable<QuestionModel> source, {
  FlashcardTopic? topicFilter,
  int limit = 36,
  QuestionSignLinkerService? signLinker,
}) {
  final QuestionSignLinkerService linker =
      signLinker ?? QuestionSignLinkerService.instance;
  final Map<FlashcardTopic, List<QuickFlashcardItem>> buckets = {
    for (final t in FlashcardTopic.values) t: <QuickFlashcardItem>[],
  };

  for (final q in source) {
    if (!isFlashcardLegallyValid2026(q)) continue;

    final String qPl = (q.questionText['pl'] ?? '').toLowerCase();
    final String ansPl = (q.answers['pl'] ?? const <String>[])
        .join(' ')
        .toLowerCase();
    final String expPl = q.explanationPl.toLowerCase();
    final String text = '$qPl $ansPl $expPl';

    final FlashcardTopic? matchedTopic = _classifyFlashcardTopic(text, q);
    if (matchedTopic == null) continue;
    if (topicFilter != null && matchedTopic != topicFilter) continue;

    final List<RoadSignModel> relatedSigns = RoadSignRepository.instance.isInitialized
        ? linker.findRelatedSignsForQuestion(
            q,
            languageCode: 'pl',
            maxResults: 2,
          )
        : const <RoadSignModel>[];

    int score = 20;
    if (_numberUnitRegex.hasMatch(text)) score += 35;
    if (relatedSigns.isNotEmpty) score += 15;
    if (q.explanationPl.trim().isNotEmpty) score += 10;
    if (q.mediaType == MediaType.image) score += 6;
    if (q.mediaType == MediaType.none) score += 4;

    final LegalCitation citation =
        LegalArticleCitationResolver.instance.resolveForQuestion(
      q,
      detectedSignCodes: relatedSigns.map((s) => s.code).toList(),
    );

    buckets[matchedTopic]!.add(
      QuickFlashcardItem(
        question: q,
        topic: matchedTopic,
        relevanceScore: score,
        relatedSigns: relatedSigns,
        legalCitation: citation,
        wordTrapPl: resolveFlashcardWordTrapPl(
          question: q,
          topic: matchedTopic,
          relatedSigns: relatedSigns,
        ),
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
  final String catLower = q.thematicCategory.toLowerCase();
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
      catLower.contains('świateł')) {
    return FlashcardTopic.exteriorLights;
  }
  if (lowerText.contains('skrzyżowani') ||
      lowerText.contains('pierwszeństw') ||
      lowerText.contains('rondo') ||
      catLower.contains('skrzyżowan') ||
      catLower.contains('pierwszeństw')) {
    return FlashcardTopic.intersections;
  }
  if (lowerText.contains('znak ') ||
      lowerText.contains('znakiem ') ||
      lowerText.contains('znaku ') ||
      catLower.contains('znaki')) {
    return FlashcardTopic.roadSigns;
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
    with TickerProviderStateMixin {
  static final SpringDescription _commitSwipeSpring =
      SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 320.0,
    ratio: 0.85,
  );
  static final SpringDescription _snapBackSwipeSpring =
      SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 320.0,
    ratio: 0.92,
  );

  bool _isLoading = true;
  Object? _loadError;

  FlashcardTopic? _selectedTopic;
  List<QuickFlashcardItem> _activeDeck = const <QuickFlashcardItem>[];
  int _currentIndex = 0;
  bool _isFlipped = false;

  static const int _dontRememberReinsertDelay = 4;

  int _knownCount = 0;
  int _partialCount = 0;
  final List<QuickFlashcardItem> _repeatQueue = <QuickFlashcardItem>[];
  final Set<int> _reinsertedQuestionIds = <int>{};
  Map<int, FlashcardProgressEntry> _progressMap =
      <int, FlashcardProgressEntry>{};

  late final AnimationController _swipeController;
  late final AnimationController _flipController;
  int _swipeGeneration = 0;
  bool _isCommittingSwipe = false;
  bool _caughtAnimatingCardOnDown = false;
  String? _loadedDeckKey;
  final FocusNode _keyboardFocusNode =
      FocusNode(debugLabel: 'flashcards_keyboard_focus');

  @override
  void initState() {
    super.initState();
    _swipeController = AnimationController.unbounded(
      vsync: this,
      value: 0.0,
    );
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      value: 0.0,
    );
    if (QuestionRepository.instance.isInitialized &&
        ProgressRepository.instance.isInitialized) {
      _isLoading = false;
      if (!RoadSignRepository.instance.isInitialized) {
        unawaited(
          RoadSignRepository.instance.ensureInitialized().then((_) {
            if (!mounted) return;
            setState(() {
              _loadedDeckKey = null;
            });
          }).catchError((_) {}),
        );
      }
    } else {
      _initializeRepos();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) &&
        (_flipController.isAnimating || _swipeController.isAnimating)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !MediaQuery.disableAnimationsOf(context)) return;
        _flipController.stop();
        _flipController.value = _isFlipped ? 1.0 : 0.0;
        if (!_isCommittingSwipe) {
          _swipeController.stop();
          _swipeController.value = 0.0;
        }
      });
    }
  }

  @override
  void dispose() {
    _swipeGeneration++;
    _swipeController.dispose();
    _flipController.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  void _resetCardMotionControllers() {
    _swipeGeneration++;
    _isCommittingSwipe = false;
    _caughtAnimatingCardOnDown = false;
    _swipeController.stop();
    _swipeController.value = 0.0;
    _flipController.stop();
    _flipController.value = 0.0;
  }

  Future<void> _initializeRepos() async {
    try {
      await Future.wait([
        QuestionRepository.instance.ensureInitialized(),
        ProgressRepository.instance.ensureInitialized(),
        RoadSignRepository.instance.ensureInitialized(),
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

    SharedPreferences? prefs;
    try {
      prefs = ref.read(sharedPreferencesProvider);
    } catch (_) {
      prefs = null;
    }
    _progressMap = FlashcardProgressStore.loadAll(
      prefs: prefs,
      licenseCode: licenseCode,
    );

    if (widget.overrideDeck != null) {
      _activeDeck = List<QuickFlashcardItem>.from(widget.overrideDeck!);
    } else {
      final allQuestions =
          QuestionRepository.instance.getAllQuestionsForLicense(licenseCode);
      final List<QuickFlashcardItem> baseDeck = selectQuickFlashcards(
        allQuestions,
        topicFilter: _selectedTopic,
      );
      // Priorytetowa kolejka Leitner / SM-2: najpierw karty do powtórki lub nowe.
      final DateTime now = DateTime.now();
      final List<QuickFlashcardItem> prioritized =
          List<QuickFlashcardItem>.from(baseDeck);
      prioritized.sort((a, b) {
        final int rankA = _deckPriorityRank(_progressMap[a.question.id], now);
        final int rankB = _deckPriorityRank(_progressMap[b.question.id], now);
        return rankA.compareTo(rankB);
      });
      _activeDeck = prioritized;
    }
    _currentIndex = 0;
    _isFlipped = false;
    _knownCount = 0;
    _partialCount = 0;
    _repeatQueue.clear();
    _reinsertedQuestionIds.clear();
  }

  static int _deckPriorityRank(FlashcardProgressEntry? entry, DateTime now) {
    if (entry == null) return 1;
    if (entry.level == FlashcardMasteryLevel.dontRemember) return 0;
    if (!entry.nextReviewAt.isAfter(now)) return 0;
    if (entry.level == FlashcardMasteryLevel.rememberPartial) return 2;
    return 3;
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
    if (_caughtAnimatingCardOnDown) {
      _caughtAnimatingCardOnDown = false;
      return;
    }
    if (_isCommittingSwipe) return;
    HapticService.selectionClick();
    final bool nextFlipped = !_isFlipped;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _isFlipped = nextFlipped;
    });
    if (reduceMotion) {
      _flipController.stop();
      _flipController.value = nextFlipped ? 1.0 : 0.0;
    } else if (nextFlipped) {
      _flipController.forward();
    } else {
      _flipController.reverse();
    }
  }

  void _handleSwipeDragDown(DragDownDetails details) {
    if (_swipeController.isAnimating &&
        (_isCommittingSwipe || _swipeController.value.abs() > 16.0)) {
      _caughtAnimatingCardOnDown = true;
      _isCommittingSwipe = false;
      _swipeGeneration++;
      _swipeController.stop();
    } else {
      _caughtAnimatingCardOnDown = false;
    }
  }

  void _handleSwipeDragStart(DragStartDetails details) {
    _caughtAnimatingCardOnDown = false;
    _isCommittingSwipe = false;
    _swipeGeneration++;
    _swipeController.stop();
  }

  void _handleSwipeDragUpdate(DragUpdateDetails details) {
    _swipeController.value += details.delta.dx;
  }

  void _handleSwipeDragEnd(
    DragEndDetails details, {
    required double cardWidth,
    required String licenseCode,
    required bool reduceMotion,
  }) {
    final double currentX = _swipeController.value;
    final double vx = details.velocity.pixelsPerSecond.dx;
    final bool shouldCommit =
        currentX.abs() > cardWidth * 0.28 || vx.abs() > 650.0;

    if (shouldCommit) {
      final bool isKnown = vx.abs() > 650.0 ? vx > 0 : currentX > 0;
      if (reduceMotion) {
        _isCommittingSwipe = false;
        unawaited(_submitSwipeDecision(
          isKnown: isKnown,
          licenseCode: licenseCode,
        ));
        return;
      }
      final double targetOffscreenX =
          (cardWidth + 140.0) * (isKnown ? 1.0 : -1.0);
      final int gen = ++_swipeGeneration;
      _isCommittingSwipe = true;
      final SpringSimulation sim = SpringSimulation(
        _commitSwipeSpring,
        currentX,
        targetOffscreenX,
        vx,
        tolerance: const Tolerance(distance: 2.0, velocity: 15.0),
      );
      unawaited(_runSwipeCommitSimulation(
        simulation: sim,
        generation: gen,
        isKnown: isKnown,
        licenseCode: licenseCode,
      ));
      return;
    }

    unawaited(_animateSwipeSnapBack(vx: vx, reduceMotion: reduceMotion));
  }

  Future<void> _runSwipeCommitSimulation({
    required SpringSimulation simulation,
    required int generation,
    required bool isKnown,
    required String licenseCode,
  }) async {
    try {
      await _swipeController.animateWith(simulation).orCancel;
    } on TickerCanceled {
      return;
    }
    if (!mounted || _swipeGeneration != generation) return;
    _isCommittingSwipe = false;
    await _submitSwipeDecision(
      isKnown: isKnown,
      licenseCode: licenseCode,
    );
  }

  Future<void> _animateSwipeSnapBack({
    double vx = 0.0,
    required bool reduceMotion,
  }) async {
    _isCommittingSwipe = false;
    final double currentX = _swipeController.value;
    if (reduceMotion || (currentX.abs() < 0.5 && vx.abs() < 10.0)) {
      _swipeGeneration++;
      _swipeController.stop();
      _swipeController.value = 0.0;
      return;
    }
    final int gen = ++_swipeGeneration;
    final SpringSimulation sim = SpringSimulation(
      _snapBackSwipeSpring,
      currentX,
      0.0,
      vx,
      tolerance: const Tolerance(distance: 0.5, velocity: 5.0),
    );
    try {
      await _swipeController.animateWith(sim).orCancel;
    } on TickerCanceled {
      return;
    }
    if (!mounted || _swipeGeneration != gen) return;
    _swipeController.value = 0.0;
  }

  void _handleSwipeDragCancel({required bool reduceMotion}) {
    if (_swipeController.value.abs() > 0.5 || _swipeController.isAnimating) {
      unawaited(_animateSwipeSnapBack(reduceMotion: reduceMotion));
    }
  }

  Future<void> _submitSwipeDecision({
    required bool isKnown,
    required String licenseCode,
  }) {
    return _submitMasteryDecision(
      level: isKnown
          ? FlashcardMasteryLevel.mastered
          : FlashcardMasteryLevel.dontRemember,
      licenseCode: licenseCode,
    );
  }

  Future<void> _submitMasteryDecision({
    required FlashcardMasteryLevel level,
    required String licenseCode,
  }) async {
    if (_currentIndex >= _activeDeck.length) return;
    final QuickFlashcardItem currentItem = _activeDeck[_currentIndex];

    switch (level) {
      case FlashcardMasteryLevel.mastered:
        HapticService.mediumImpact();
      case FlashcardMasteryLevel.rememberPartial:
        HapticService.lightImpact();
      case FlashcardMasteryLevel.dontRemember:
        HapticService.heavyImpact();
    }

    _resetCardMotionControllers();
    setState(() {
      switch (level) {
        case FlashcardMasteryLevel.mastered:
          _knownCount++;
          _repeatQueue.removeWhere(
            (item) => item.question.id == currentItem.question.id,
          );
        case FlashcardMasteryLevel.rememberPartial:
          _partialCount++;
          _repeatQueue.removeWhere(
            (item) => item.question.id == currentItem.question.id,
          );
        case FlashcardMasteryLevel.dontRemember:
          if (!_repeatQueue.any(
            (item) => item.question.id == currentItem.question.id,
          )) {
            _repeatQueue.add(currentItem);
          }
          if (_reinsertedQuestionIds.add(currentItem.question.id) &&
              _currentIndex + 1 < _activeDeck.length) {
            final int insertIndex = math.min(
              _activeDeck.length,
              _currentIndex + 1 + _dontRememberReinsertDelay,
            );
            _activeDeck.insert(insertIndex, currentItem);
          }
      }
      _currentIndex++;
      _isFlipped = false;
    });

    SharedPreferences? prefs;
    try {
      prefs = ref.read(sharedPreferencesProvider);
    } catch (_) {
      prefs = null;
    }

    final FlashcardProgressEntry savedEntry =
        await FlashcardProgressStore.saveDecision(
      prefs: prefs,
      licenseCode: licenseCode,
      questionId: currentItem.question.id,
      level: level,
    );
    if (mounted) {
      setState(() {
        _progressMap[currentItem.question.id] = savedEntry;
      });
      try {
        ref.read(progressRevisionProvider.notifier).bump();
      } catch (_) {}
    }
  }

  KeyEventResult _handleKeyEvent(
    FocusNode node,
    KeyEvent event,
    String licenseCode,
    bool finished,
  ) {
    if (event is! KeyDownEvent || finished) return KeyEventResult.ignored;
    final LogicalKeyboardKey key = event.logicalKey;
    if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.enter) {
      _flipCard();
      return KeyEventResult.handled;
    }
    if (!_isFlipped) {
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.digit1 ||
        key == LogicalKeyboardKey.numpad1 ||
        key == LogicalKeyboardKey.arrowLeft) {
      _submitMasteryDecision(
        level: FlashcardMasteryLevel.dontRemember,
        licenseCode: licenseCode,
      );
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit2 ||
        key == LogicalKeyboardKey.numpad2) {
      _submitMasteryDecision(
        level: FlashcardMasteryLevel.rememberPartial,
        licenseCode: licenseCode,
      );
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit3 ||
        key == LogicalKeyboardKey.numpad3 ||
        key == LogicalKeyboardKey.arrowRight) {
      _submitMasteryDecision(
        level: FlashcardMasteryLevel.mastered,
        licenseCode: licenseCode,
      );
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _restartWithRepeats() {
    HapticService.lightImpact();
    _resetCardMotionControllers();
    setState(() {
      _activeDeck = List<QuickFlashcardItem>.from(_repeatQueue);
      _repeatQueue.clear();
      _reinsertedQuestionIds.clear();
      _currentIndex = 0;
      _knownCount = 0;
      _partialCount = 0;
      _isFlipped = false;
    });
  }

  void _resetFullDeck(String licenseCode) {
    HapticService.lightImpact();
    _resetCardMotionControllers();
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
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: (node, event) =>
          _handleKeyEvent(node, event, licenseCode, finished),
      child: Scaffold(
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
                          _resetCardMotionControllers();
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
                            _resetCardMotionControllers();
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
                          reduceMotion: reduceMotion,
                        ),
                ),
              ],
            ),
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
    required bool reduceMotion,
  }) {
    final FlashcardProgressEntry? savedProgress =
        _progressMap[item.question.id];
    final QuickFlashcardItem? nextItem =
        (_currentIndex + 1 < _activeDeck.length)
            ? _activeDeck[_currentIndex + 1]
            : null;

    final Widget flipSurface = GestureDetector(
      key: const Key('flashcard_flip_surface'),
      onTap: _flipCard,
      child: AnimatedBuilder(
        animation: _flipController,
        builder: (context, _) {
          final double rawT = _flipController.value;
          final double curvedT =
              reduceMotion ? rawT : Curves.easeInOutCubic.transform(rawT);
          final bool showBack = curvedT >= 0.5;
          final double angle = reduceMotion
              ? 0.0
              : (showBack ? (curvedT - 1.0) * math.pi : curvedT * math.pi);
          final Widget face = showBack
              ? _FlashcardBackFace(
                  key: ValueKey<String>('back_${_currentIndex}_${item.question.id}'),
                  item: item,
                  languageCode: langCode,
                  savedProgress: savedProgress,
                )
              : _FlashcardFrontFace(
                  key: ValueKey<String>('front_${_currentIndex}_${item.question.id}'),
                  item: item,
                  languageCode: langCode,
                  savedProgress: savedProgress,
                );
          if (reduceMotion) return face;
          final Matrix4 matrix = Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(angle);
          return Transform(
            transform: matrix,
            alignment: Alignment.center,
            child: face,
          );
        },
      ),
    );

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
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double cardWidth =
                    constraints.maxWidth > 0 ? constraints.maxWidth : 340.0;
                final Widget? previewCard = nextItem == null
                    ? null
                    : IgnorePointer(
                        child: ExcludeSemantics(
                          child: _FlashcardNextPreviewCard(
                            key: ValueKey<String>(
                              'preview_${nextItem.question.id}',
                            ),
                            item: nextItem,
                            languageCode: langCode,
                          ),
                        ),
                      );

                return GestureDetector(
                  key: const Key('flashcard_swipe_area'),
                  onHorizontalDragDown: _handleSwipeDragDown,
                  onHorizontalDragStart: _handleSwipeDragStart,
                  onHorizontalDragUpdate: _handleSwipeDragUpdate,
                  onHorizontalDragEnd: (details) => _handleSwipeDragEnd(
                    details,
                    cardWidth: cardWidth,
                    licenseCode: licenseCode,
                    reduceMotion: reduceMotion,
                  ),
                  onHorizontalDragCancel: () => _handleSwipeDragCancel(
                    reduceMotion: reduceMotion,
                  ),
                  child: AnimatedBuilder(
                    animation: _swipeController,
                    builder: (context, _) {
                      final double offsetX = _swipeController.value;
                      final double dragFraction = reduceMotion
                          ? 0.0
                          : (offsetX.abs() / (cardWidth * 0.65))
                              .clamp(0.0, 1.0);
                      final double nextScale =
                          reduceMotion ? 0.95 : (0.95 + 0.05 * dragFraction);
                      final double swipeProgress =
                          (offsetX / 110.0).clamp(-1.0, 1.0);
                      final bool draggingRight = offsetX > 18;
                      final bool draggingLeft = offsetX < -18;
                      final double fadeOutOpacity = (!reduceMotion &&
                              offsetX.abs() > cardWidth * 0.8)
                          ? (1.0 -
                                  ((offsetX.abs() - cardWidth * 0.8) /
                                      (cardWidth * 0.45)))
                              .clamp(0.0, 1.0)
                          : 1.0;

                      return Stack(
                        clipBehavior: Clip.none,
                        fit: StackFit.expand,
                        children: [
                          if (previewCard != null)
                            Positioned.fill(
                              child: Transform.scale(
                                key: const Key('flashcard_next_preview_scale'),
                                scale: nextScale,
                                alignment: Alignment.center,
                                child: previewCard,
                              ),
                            ),
                          Positioned.fill(
                            child: Opacity(
                              opacity: fadeOutOpacity,
                              child: Transform.translate(
                                offset: Offset(offsetX, 0),
                                child: Transform.rotate(
                                  angle: reduceMotion ? 0.0 : offsetX * 0.0008,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      flipSurface,
                                      if (draggingRight || draggingLeft)
                                        Positioned(
                                          top: 18,
                                          left: draggingRight ? 18 : null,
                                          right: draggingLeft ? 18 : null,
                                          child: IgnorePointer(
                                            child: Opacity(
                                              opacity: swipeProgress
                                                  .abs()
                                                  .clamp(0.25, 1.0),
                                              child: Transform.rotate(
                                                angle: reduceMotion
                                                    ? 0.0
                                                    : (draggingRight
                                                        ? -0.12
                                                        : 0.12),
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 14,
                                                    vertical: 8,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: draggingRight
                                                        ? colors.successSurface
                                                        : colors.errorSurface,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            12),
                                                    border: Border.all(
                                                      color: draggingRight
                                                          ? colors.success
                                                          : colors.error,
                                                      width: 2,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    draggingRight
                                                        ? T.t('🟢 Umiem na 100%')
                                                        : T.t(
                                                            '🔴 Powtórz za chwilę',
                                                          ),
                                                    style: AppTypography
                                                        .titleSmall
                                                        .copyWith(
                                                      color: draggingRight
                                                          ? colors.success
                                                          : colors.error,
                                                      fontWeight:
                                                          FontWeight.w800,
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
                        ],
                      );
                    },
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          SafeArea(
            top: false,
            child: Builder(
              builder: (context) {
                final Widget bottomControls = !_isFlipped
                    ? SizedBox(
                        height: 52,
                        child: FilledButton(
                          key: const Key('flashcard_reveal_answer_button'),
                          onPressed: _flipCard,
                          style: FilledButton.styleFrom(
                            backgroundColor: colors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.flip_rounded, size: 20),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  T.t('Odwróć kartę i sprawdź odpowiedź'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.labelLarge.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (MediaQuery.of(context).size.width >= 460) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '[Spacja]',
                                    style: AppTypography.labelSmall.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _MasteryActionButton(
                            key: const Key('flashcard_level_dont_remember'),
                            label:
                                T.t(FlashcardMasteryLevel.dontRemember.labelPl),
                            shortcutHint: '[1]',
                            foreground: colors.error,
                            background: colors.errorSurface,
                            borderColor: colors.error.withValues(alpha: 0.45),
                            onPressed: () => _submitMasteryDecision(
                              level: FlashcardMasteryLevel.dontRemember,
                              licenseCode: licenseCode,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _MasteryActionButton(
                            key: const Key('flashcard_level_remember_partial'),
                            label: T.t(
                              FlashcardMasteryLevel.rememberPartial.labelPl,
                            ),
                            shortcutHint: '[2]',
                            foreground: colors.warning,
                            background: colors.warningSurface,
                            borderColor: colors.warning.withValues(alpha: 0.45),
                            onPressed: () => _submitMasteryDecision(
                              level: FlashcardMasteryLevel.rememberPartial,
                              licenseCode: licenseCode,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _MasteryActionButton(
                            key: const Key('flashcard_level_mastered'),
                            label: T.t(FlashcardMasteryLevel.mastered.labelPl),
                            shortcutHint: '[3]',
                            foreground: Colors.white,
                            background: colors.success,
                            borderColor: colors.success,
                            isFilled: true,
                            onPressed: () => _submitMasteryDecision(
                              level: FlashcardMasteryLevel.mastered,
                              licenseCode: licenseCode,
                            ),
                          ),
                        ],
                      );
                if (reduceMotion) return bottomControls;
                return AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: bottomControls,
                );
              },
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
                T.t('Postęp został zapisany w algorytmie SM-2 i zsynchronizowany z OSK.'),
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  _SummaryPill(
                    label: T.tf('Umiem ✓: {count}', {'count': _knownCount}),
                    color: colors.success,
                    background: colors.successSurface,
                  ),
                  _SummaryPill(
                    label: T.tf('Kojarzę 🟡: {count}', {'count': _partialCount}),
                    color: colors.warning,
                    background: colors.warningSurface,
                  ),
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

class _FlashcardNextPreviewCard extends StatelessWidget {
  final QuickFlashcardItem item;
  final String languageCode;

  const _FlashcardNextPreviewCard({
    super.key,
    required this.item,
    required this.languageCode,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final QuestionModel q = item.question;

    return AppCard(
      key: const Key('flashcard_next_preview_card'),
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
              const Spacer(),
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
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      item.topic.icon,
                      size: 28,
                      color: colors.primary,
                    ),
                  ),
                  Text(
                    q.getQuestion(languageCode),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTypography.titleMedium.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w600,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FlashcardFrontFace extends StatelessWidget {
  final QuickFlashcardItem item;
  final String languageCode;
  final FlashcardProgressEntry? savedProgress;

  const _FlashcardFrontFace({
    super.key,
    required this.item,
    required this.languageCode,
    this.savedProgress,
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
              if (savedProgress != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    savedProgress!.level.shortLabelPl,
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const Spacer(),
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
                    if (item.relatedSigns.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _FlashcardSignsStrip(
                          key: const Key('flashcard_front_signs_strip'),
                          signs: item.relatedSigns,
                          languageCode: languageCode,
                          interactiveZoomOnTap: false,
                        ),
                      ),
                    if (q.mediaType == MediaType.image &&
                        q.mediaFileName.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: SizedBox(
                            height: 150,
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
                    else if (item.relatedSigns.isEmpty)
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
                  T.t('Dotknij kartę, aby odwrócić • [Spacja]'),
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
  final FlashcardProgressEntry? savedProgress;

  const _FlashcardBackFace({
    super.key,
    required this.item,
    required this.languageCode,
    this.savedProgress,
  });

  @override
  State<_FlashcardBackFace> createState() => _FlashcardBackFaceState();
}

class _FlashcardBackFaceState extends State<_FlashcardBackFace> {
  String? _translatedExplanation;
  bool _detailsExpanded = false;

  @override
  void initState() {
    super.initState();
    _loadTranslationIfNeeded();
  }

  @override
  void didUpdateWidget(covariant _FlashcardBackFace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.question.id != widget.item.question.id) {
      _detailsExpanded = false;
      _translatedExplanation = null;
      _loadTranslationIfNeeded();
    }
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
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final String expPl = widget.item.question.explanationPl;
    final String rationale = expPl.trim().isEmpty
        ? T.t('Zapamiętaj tę zasadę przed egzaminem teoretycznym WORD.')
        : (_translatedExplanation ?? expPl);
    final LegalCitation citation = widget.item.effectiveLegalCitation;
    final String wordTrap = widget.item.effectiveWordTrapPl;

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
                    color: colors.successText,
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
          const SizedBox(height: 14),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _resolveAnswerDisplay(),
                    style: AppTypography.titleLarge.copyWith(
                      color: colors.successText,
                      fontWeight: FontWeight.w800,
                      height: 1.35,
                    ),
                  ),
                  if (widget.item.relatedSigns.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _FlashcardSignsStrip(
                      key: const Key('flashcard_back_signs_strip'),
                      signs: widget.item.relatedSigns,
                      languageCode: widget.languageCode,
                      badgeSize: 60,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Divider(
                    height: 1,
                    color: colors.success.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 12),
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
                  const SizedBox(height: 12),
                  Semantics(
                    button: true,
                    expanded: _detailsExpanded,
                    label: T.t('Podstawa prawna i pułapka WORD'),
                    child: Material(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        key: const Key('flashcard_details_toggle'),
                        onTap: () {
                          HapticService.selectionClick();
                          setState(() {
                            _detailsExpanded = !_detailsExpanded;
                          });
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: colors.border),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.gavel_rounded,
                                size: 16,
                                color: colors.primaryText,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  T.t('Podstawa prawna i pułapka WORD'),
                                  style: AppTypography.labelMedium.copyWith(
                                    color: colors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              AnimatedRotation(
                                turns: _detailsExpanded ? 0.5 : 0.0,
                                duration: reduceMotion
                                    ? Duration.zero
                                    : const Duration(milliseconds: 180),
                                curve: Curves.easeOutCubic,
                                child: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 20,
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  ExcludeSemantics(
                    excluding: !_detailsExpanded,
                    child: IgnorePointer(
                      ignoring: !_detailsExpanded,
                      child: FocusScope(
                        canRequestFocus: _detailsExpanded,
                        child: ClipRect(
                          key: const Key('flashcard_details_collapsible'),
                          child: AnimatedAlign(
                            alignment: Alignment.topCenter,
                            heightFactor: _detailsExpanded ? 1.0 : 0.0,
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 200),
                            curve: Curves.easeOutCubic,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _FlashcardKnowledgePill(
                                    key: const Key('flashcard_legal_basis_pill'),
                                    title: citation
                                        .localizedPill(widget.languageCode),
                                    body: citation.topicSummary,
                                    accentColor: colors.primaryText,
                                    borderColor:
                                        colors.primary.withValues(alpha: 0.35),
                                    backgroundColor:
                                        colors.primary.withValues(alpha: 0.08),
                                  ),
                                  const SizedBox(height: 8),
                                  _FlashcardKnowledgePill(
                                    key: const Key('flashcard_word_trap_pill'),
                                    title: '⚠️ ${T.t('Pułapka WORD')}',
                                    body: wordTrap,
                                    accentColor: colors.warningText,
                                    borderColor:
                                        colors.warning.withValues(alpha: 0.4),
                                    backgroundColor: colors.warningSurface,
                                  ),
                                ],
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
          const SizedBox(height: 10),
          Text(
            T.t('← Powtórz za chwilę   •   Umiem na 100% →'),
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

class _FlashcardSignsStrip extends StatelessWidget {
  final List<RoadSignModel> signs;
  final String languageCode;
  final double badgeSize;
  final bool interactiveZoomOnTap;

  const _FlashcardSignsStrip({
    super.key,
    required this.signs,
    required this.languageCode,
    this.badgeSize = 68,
    this.interactiveZoomOnTap = true,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        for (final RoadSignModel sign in signs)
          RoadSignBadge(
            code: sign.code,
            category: sign.category,
            svgOrIconType: sign.svgOrIconType,
            officialAssetPath: sign.officialAssetPath,
            size: badgeSize,
            showCodeLabel: true,
            interactiveZoomOnTap: interactiveZoomOnTap,
            signName: sign.getLocalizedName(
              AppLanguage.fromCode(languageCode).legacyIndex,
            ),
            legalRule: sign.legalRule.isNotEmpty
                ? sign.legalRule
                : sign.descriptionPl,
          ),
      ],
    );
  }
}

class _FlashcardKnowledgePill extends StatelessWidget {
  final String title;
  final String body;
  final Color accentColor;
  final Color? borderColor;
  final Color backgroundColor;

  const _FlashcardKnowledgePill({
    super.key,
    required this.title,
    required this.body,
    required this.accentColor,
    this.borderColor,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: borderColor ?? accentColor.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.labelMedium.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (body.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              body,
              style: AppTypography.bodySmall.copyWith(
                color: colors.textPrimary,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MasteryActionButton extends StatelessWidget {
  final String label;
  final String shortcutHint;
  final Color foreground;
  final Color background;
  final Color borderColor;
  final bool isFilled;
  final VoidCallback onPressed;

  const _MasteryActionButton({
    super.key,
    required this.label,
    required this.shortcutHint,
    required this.foreground,
    required this.background,
    required this.borderColor,
    this.isFilled = false,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final Widget content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelMedium.copyWith(
              color: foreground,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: foreground.withValues(alpha: isFilled ? 0.2 : 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            shortcutHint,
            style: AppTypography.labelSmall.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );

    if (isFilled) {
      return SizedBox(
        height: 44,
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: background,
            foregroundColor: foreground,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: content,
        ),
      );
    }

    return SizedBox(
      height: 44,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          side: BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: content,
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
    return AppBackButton(onPressed: onPressed);
  }
}
