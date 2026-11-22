import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/localization/multilingual_question_explanation_service.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/shared/widgets/answer_buttons.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:nauka_jazdy/shared/widgets/explanation_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Kategoria podchwytliwej pułapki egzaminacyjnej WORD.
enum ExamTrapType {
  tramAndBrokenPriority,
  policeAndSignals,
  doubleNegationYesNo,
  prohibitionWithPlate,
  highRiskOther;

  String get labelPl => switch (this) {
        ExamTrapType.tramAndBrokenPriority => 'Tramwaj i łamane pierwszeństwo',
        ExamTrapType.policeAndSignals => 'Policjant i sygnalizacja',
        ExamTrapType.doubleNegationYesNo => 'Podwójne przeczenia Tak/Nie',
        ExamTrapType.prohibitionWithPlate => 'Zakaz z tabliczką wyjątku',
        ExamTrapType.highRiskOther => 'Wysokie ryzyko (3 pkt)',
      };

  String get shortLabelPl => switch (this) {
        ExamTrapType.tramAndBrokenPriority => 'Tramwaj i łamane',
        ExamTrapType.policeAndSignals => 'Policjant i światła',
        ExamTrapType.doubleNegationYesNo => 'Podwójne przeczenia',
        ExamTrapType.prohibitionWithPlate => 'Zakazy z tabliczką',
        ExamTrapType.highRiskOther => 'Inne 3 pkt',
      };
}

/// Pojedyncze pytanie zakwalifikowane do rankingu Top 100 Pułapek WORD.
@immutable
class ExamTrapEntry {
  final int rank;
  final QuestionModel question;
  final ExamTrapType trapType;
  final int riskScore;
  final String trapReason;

  const ExamTrapEntry({
    required this.rank,
    required this.question,
    required this.trapType,
    required this.riskScore,
    required this.trapReason,
  });
}

/// Automatycznie selekcjonuje do 100 najtrudniejszych 3-punktowych pytań dla danej
/// kategorii prawa jazdy, dbając o zrównoważoną reprezentację 4 głównych typów pułapek WORD.
List<ExamTrapEntry> selectTop100ExamTraps(
  Iterable<QuestionModel> licenseQuestions, {
  int limit = 100,
}) {
  final List<_ScoredTrapCandidate> candidates = [];
  for (final q in licenseQuestions) {
    if (q.points != 3) continue;
    candidates.add(_scoreTrapCandidate(q));
  }

  candidates.sort((a, b) {
    final int scoreCompare = b.riskScore.compareTo(a.riskScore);
    if (scoreCompare != 0) return scoreCompare;
    return a.question.id.compareTo(b.question.id);
  });

  final Map<ExamTrapType, List<_ScoredTrapCandidate>> buckets = {
    for (final type in ExamTrapType.values) type: <_ScoredTrapCandidate>[],
  };
  for (final c in candidates) {
    buckets[c.trapType]!.add(c);
  }

  final List<ExamTrapType> corePillars = <ExamTrapType>[
    ExamTrapType.tramAndBrokenPriority,
    ExamTrapType.policeAndSignals,
    ExamTrapType.doubleNegationYesNo,
    ExamTrapType.prohibitionWithPlate,
  ];

  final int targetCount = math.min(limit, candidates.length);
  final int perPillarQuota = math.max(1, targetCount ~/ corePillars.length);
  final List<_ScoredTrapCandidate> chosen = [];
  final Set<int> chosenIds = <int>{};

  // Najpierw zapewniamy zrównoważony dobór po 25 pułapek z każdego z 4 filarów.
  for (final pillar in corePillars) {
    final list = buckets[pillar]!;
    for (int i = 0; i < list.length && i < perPillarQuota; i++) {
      if (chosen.length >= targetCount) break;
      final item = list[i];
      if (chosenIds.add(item.question.id)) {
        chosen.add(item);
      }
    }
  }

  // Następnie uzupełniamy pozostałe miejsca najwyżej punktowanymi pułapkami ogólnymi.
  for (final item in candidates) {
    if (chosen.length >= targetCount) break;
    if (chosenIds.add(item.question.id)) {
      chosen.add(item);
    }
  }

  // Ustawiamy finalny ranking od najwyższego wskaźnika ryzyka.
  chosen.sort((a, b) {
    final int scoreCompare = b.riskScore.compareTo(a.riskScore);
    if (scoreCompare != 0) return scoreCompare;
    return a.question.id.compareTo(b.question.id);
  });

  return <ExamTrapEntry>[
    for (int i = 0; i < chosen.length; i++)
      ExamTrapEntry(
        rank: i + 1,
        question: chosen[i].question,
        trapType: chosen[i].trapType,
        riskScore: chosen[i].riskScore,
        trapReason: chosen[i].trapReason,
      ),
  ];
}

class _ScoredTrapCandidate {
  final QuestionModel question;
  final ExamTrapType trapType;
  final int riskScore;
  final String trapReason;

  const _ScoredTrapCandidate({
    required this.question,
    required this.trapType,
    required this.riskScore,
    required this.trapReason,
  });
}

_ScoredTrapCandidate _scoreTrapCandidate(QuestionModel q) {
  final String qPl = (q.questionText['pl'] ?? '').toLowerCase();
  final String expPl = q.explanationPl.toLowerCase();
  final String catPl = q.thematicCategory.toLowerCase();
  final String combined = '$qPl $expPl $catPl';

  int tramScore = 0;
  final bool hasTram =
      combined.contains('tramwaj') || combined.contains('szynow');
  final bool hasBrokenPriority = combined.contains('t-6') ||
      combined.contains('łaman') ||
      combined.contains('pierwszeństw');
  if (hasTram) tramScore += 34;
  if (combined.contains('t-6') || combined.contains('łaman')) tramScore += 38;
  if (hasTram && hasBrokenPriority) tramScore += 24;
  if (catPl.contains('pierwszeństwo') && (hasTram || combined.contains('t-6'))) {
    tramScore += 14;
  }

  int policeScore = 0;
  final bool hasController = combined.contains('policjant') ||
      combined.contains('kierując') ||
      combined.contains('osobą uprawnion') ||
      catPl.contains('osoby uprawnione');
  final bool hasSignals = combined.contains('sygnal') ||
      combined.contains('świetl') ||
      combined.contains('czerwone') ||
      combined.contains('zielon');
  if (hasController) policeScore += 34;
  if (hasController && hasSignals) policeScore += 42;
  if (combined.contains('mimo') && hasController) policeScore += 18;
  if (combined.contains('nadrzędn')) policeScore += 16;

  int negationScore = 0;
  if (q.isYesNo) {
    final bool hasZabrania = combined.contains('zabrania');
    final bool hasNegationPhrase = combined.contains('nie wolno') ||
        combined.contains('nie masz prawa') ||
        combined.contains('nie dotyczy') ||
        combined.contains('mimo') ||
        combined.contains('zakaz') ||
        combined.contains('nigdy');
    if (hasZabrania) negationScore += 44;
    if (hasNegationPhrase) negationScore += 28;
    if (hasZabrania && (qPl.contains('nie ') || combined.contains('mimo'))) {
      negationScore += 22;
    }
  }

  int plateScore = 0;
  final bool hasProhibitionContext =
      catPl.contains('zakazu') || combined.contains('zakaz') || combined.contains('b-');
  if (combined.contains('nie dotyczy')) plateScore += 44;
  if (combined.contains('tabliczk') && hasProhibitionContext) plateScore += 42;
  if (combined.contains('wyjąt') || combined.contains('wyłączen')) {
    plateScore += 24;
  }

  // Wybór dominującej kategorii podchwytliwości.
  final List<({ExamTrapType type, int score})> rankedScores = [
    (type: ExamTrapType.tramAndBrokenPriority, score: tramScore),
    (type: ExamTrapType.policeAndSignals, score: policeScore),
    (type: ExamTrapType.doubleNegationYesNo, score: negationScore),
    (type: ExamTrapType.prohibitionWithPlate, score: plateScore),
  ]..sort((a, b) => b.score.compareTo(a.score));

  final best = rankedScores.first;
  final ExamTrapType chosenType =
      best.score >= 30 ? best.type : ExamTrapType.highRiskOther;

  int totalScore = best.score;
  if (q.mediaType == MediaType.video) totalScore += 6;
  if (q.explanationPl.trim().isNotEmpty) totalScore += 4;
  if (best.score < 30) {
    totalScore = 15 + (q.mediaType == MediaType.video ? 6 : 0);
  }

  return _ScoredTrapCandidate(
    question: q,
    trapType: chosenType,
    riskScore: totalScore,
    trapReason: _buildTrapReason(chosenType, q),
  );
}

String _buildTrapReason(ExamTrapType type, QuestionModel q) {
  final String text = '${q.questionText['pl'] ?? ''} ${q.explanationPl}'
      .toLowerCase();

  return switch (type) {
    ExamTrapType.tramAndBrokenPriority => text.contains('t-6')
        ? T.t(
            'Podchwytliwość polega na przebiegu drogi z pierwszeństwem pokazanym na tabliczce T-6 (łamane pierwszeństwo) — gruba linia może skręcać, co zmienia kolejność przejazdu wbrew intuicji jazdy na wprost.',
          )
        : text.contains('tramwaj') || text.contains('szynow')
            ? T.t(
                'Pułapka dotyczy uprzywilejowanej pozycji tramwaju: pojazd szynowy często ma pierwszeństwo nawet wtedy, gdy nadjeżdżasz z jego prawej strony (sprawdź znaki oraz czy nie wyjeżdża z pętli).',
              )
            : T.t(
                'Skrzyżowanie o nietypowym układzie pierwszeństwa: najpierw sprawdź znaki i tabliczki kierunkowe, a dopiero przy ich braku zastosuj regułę prawej ręki.',
              ),
    ExamTrapType.policeAndSignals => T.t(
        'Klasyczna pułapka hierarchii art. 5 PRD: sygnały dawane przez policjanta / osobę uprawnioną są ważniejsze niż zielone światło sygnalizatora i znaki drogowe — postawa przodem lub tyłem zawsze oznacza bezwzględny zakaz wjazdu!',
      ),
    ExamTrapType.doubleNegationYesNo => T.tf(
        'Pułapka językowa WORD („zabrania się / nie wolno / mimo”): odpowiedź „{answer}” potwierdza lub neguje ZAKAZ zawarty w pytaniu, a nie samą możliwość wykonania manewru. Przeczytaj dokładnie pytanie bez pośpiechu!',
        {'answer': T.t(q.correctAnswer)},
      ),
    ExamTrapType.prohibitionWithPlate => T.t(
        'Znak zakazu może być ograniczony tabliczką pod spodem (np. „Nie dotyczy…” lub określoną kategorią/masą pojazdu). Zawsze połącz symbol znaku zakazu z treścią tabliczki uzupełniającej!',
      ),
    ExamTrapType.highRiskOther => T.t(
        'Pytanie za maksymalną wagę 3 punkty dotyczy sytuacji krytycznej dla bezpieczeństwa ruchu — na egzaminie państwowym taki błąd pochłania niemal połowę limitu (3 z max 6 punktów karnych).',
      ),
  };
}

/// Ekran modułu „Top 100 Pułapek Egzaminacyjnych WORD”.
class ExamTrapsScreen extends ConsumerStatefulWidget {
  const ExamTrapsScreen({super.key});

  @override
  ConsumerState<ExamTrapsScreen> createState() => _ExamTrapsScreenState();
}

class _ExamTrapsScreenState extends ConsumerState<ExamTrapsScreen> {
  bool _isLoading = true;
  Object? _loadError;
  ExamTrapType? _selectedFilter;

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

  Future<void> _openTrapSession(
    List<ExamTrapEntry> entries,
    int initialIndex,
    String licenseCode,
  ) async {
    if (entries.isEmpty) return;
    HapticService.lightImpact();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ExamTrapSolverScreen(
          entries: entries,
          initialIndex: initialIndex,
          licenseCode: licenseCode,
        ),
      ),
    );
    if (mounted) {
      setState(() {});
    }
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
          leading: _TrapsBackButton(onPressed: _handleBack),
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
          leading: _TrapsBackButton(onPressed: _handleBack),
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
    ref.watch(progressRevisionProvider);

    final String licenseCode = settings.licenseCategory.code;
    final String langCode = settings.language.code;
    final allLicenseQuestions =
        QuestionRepository.instance.getAllQuestionsForLicense(licenseCode);
    final List<ExamTrapEntry> topTraps =
        selectTop100ExamTraps(allLicenseQuestions);

    final List<ExamTrapEntry> filtered = _selectedFilter == null
        ? topTraps
        : topTraps
            .where((e) => e.trapType == _selectedFilter)
            .toList(growable: false);

    final progressRepo = ProgressRepository.instance;
    int masteredCount = 0;
    for (final entry in topTraps) {
      if (progressRepo
              .getQuestionProgress(licenseCode, entry.question.id)
              .status ==
          QuestionStatus.correct) {
        masteredCount++;
      }
    }

    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 680.0);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leadingWidth: 60,
        leading: _TrapsBackButton(onPressed: _handleBack),
        titleSpacing: 4,
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              T.t('Top 100 Pułapek WORD'),
              style: AppTypography.titleLarge.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              T.tf('Kat. {code} • Tylko pytania za 3 pkt', {'code': licenseCode}),
              style: AppTypography.labelSmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: uiWidth,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppCard(
                        padding: const EdgeInsets.all(20),
                        backgroundColor: colors.card,
                        borderColor: colors.warning.withValues(alpha: 0.45),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: ExamTrapBadge(
                                key: Key('exam_traps_hero_badge'),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              T.t('Top 100 Pułapek Egzaminacyjnych WORD'),
                              style: AppTypography.titleLarge.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              T.t(
                                'Najbardziej podchwytliwe pytania za 3 pkt: skrzyżowania z tramwajem, łamane pierwszeństwo T-6, policjant w obecności sygnalizacji, podwójne przeczenia „Tak/Nie" i zakazy z tabliczką wyjątku.',
                              ),
                              style: AppTypography.bodySmall.copyWith(
                                color: colors.textSecondary,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  T.t('Opanowane pułapki'),
                                  style: AppTypography.labelMedium.copyWith(
                                    color: colors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '$masteredCount / ${topTraps.length}',
                                  style: AppTypography.labelLarge.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: topTraps.isEmpty
                                    ? 0.0
                                    : (masteredCount / topTraps.length)
                                        .clamp(0.0, 1.0),
                                minHeight: 7,
                                backgroundColor: colors.surfaceElevated,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  colors.warning,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              key: const Key('exam_traps_start_button'),
                              onPressed: filtered.isEmpty
                                  ? null
                                  : () => _openTrapSession(
                                        filtered,
                                        0,
                                        licenseCode,
                                      ),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(double.infinity, 48),
                                backgroundColor: colors.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: Text(
                                T.tf(
                                  'Rozpocznij trening pułapek ({count})',
                                  {'count': filtered.length},
                                ),
                                style: AppTypography.labelLarge.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _TrapFilterChip(
                            label: '${T.t('Wszystkie')} (${topTraps.length})',
                            selected: _selectedFilter == null,
                            onTap: () => setState(() => _selectedFilter = null),
                          ),
                          for (final pillar in const [
                            ExamTrapType.tramAndBrokenPriority,
                            ExamTrapType.policeAndSignals,
                            ExamTrapType.doubleNegationYesNo,
                            ExamTrapType.prohibitionWithPlate,
                          ])
                            _TrapFilterChip(
                              label: T.t(pillar.shortLabelPl),
                              selected: _selectedFilter == pillar,
                              onTap: () =>
                                  setState(() => _selectedFilter = pillar),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: SliverList.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final entry = filtered[i];
                    final status = progressRepo
                        .getQuestionProgress(licenseCode, entry.question.id)
                        .status;
                    final Color statusColor = switch (status) {
                      QuestionStatus.correct => colors.success,
                      QuestionStatus.wrong => colors.error,
                      QuestionStatus.unseen => colors.textSecondary,
                    };

                    return KeyedSubtree(
                      key: ValueKey('trap_item_${entry.question.id}'),
                      child: AppCard(
                        key: Key('exam_trap_card_${entry.question.id}'),
                        onTap: () => _openTrapSession(filtered, i, licenseCode),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: statusColor.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Text(
                                '${entry.rank}',
                                style: AppTypography.labelLarge.copyWith(
                                  color: statusColor,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colors.warningSurface,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          entry.trapType.shortLabelPl,
                                          style: AppTypography.labelSmall
                                              .copyWith(
                                            color: colors.warning,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colors.errorSurface,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          '#${entry.question.id} • ${T.tf('{points} pkt', {'points': 3})}',
                                          style: AppTypography.labelSmall
                                              .copyWith(
                                            color: colors.error,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    entry.question.getQuestion(langCode),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: colors.textPrimary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: colors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Specjalna odznaka `⚠️ Pułapka WORD (3 pkt)` wyświetlana na ekranie pytania treningowego.
class ExamTrapBadge extends StatelessWidget {
  const ExamTrapBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: colors.warningSurface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: colors.error.withValues(alpha: 0.45),
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            T.t('⚠️ Pułapka WORD (3 pkt)'),
            style: AppTypography.labelMedium.copyWith(
              color: colors.error,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ekran rozwiązywania wybranej pułapki z odznaką `⚠️ Pułapka WORD (3 pkt)` oraz
/// wyróżnieniem przyczyny podchwytliwości w karcie wyjaśnienia.
class ExamTrapSolverScreen extends StatefulWidget {
  final List<ExamTrapEntry> entries;
  final int initialIndex;
  final String licenseCode;

  const ExamTrapSolverScreen({
    super.key,
    required this.entries,
    this.initialIndex = 0,
    required this.licenseCode,
  });

  @override
  State<ExamTrapSolverScreen> createState() => _ExamTrapSolverScreenState();
}

class _ExamTrapSolverScreenState extends State<ExamTrapSolverScreen> {
  late final PageController _pageController;
  late int _currentIndex;

  final Map<int, int> _selectedAnswers = <int, int>{};
  final Set<int> _madeMistakes = <int>{};
  final Map<int, bool> _favoriteOverrides = <int, bool>{};

  String get _langCode => switch (T.aktualnyJezyk) {
        1 => 'en',
        2 => 'de',
        3 => 'uk',
        _ => 'pl',
      };

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.entries.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.entries.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  bool _isSelectionCorrect(int selectedValue, QuestionModel question) {
    final normalized = question.correctAnswer.trim();
    if (question.isYesNo) {
      return (normalized == 'Tak' && selectedValue == 2) ||
          (normalized == 'Nie' && selectedValue == 1);
    }
    return (normalized == 'A' && selectedValue == 1) ||
        (normalized == 'B' && selectedValue == 2) ||
        (normalized == 'C' && selectedValue == 3);
  }

  void _notifyProgressChanged() {
    try {
      ProviderScope.containerOf(context, listen: false)
          .read(progressRevisionProvider.notifier)
          .bump();
    } catch (_) {}
  }

  Future<void> _handleSelectAnswer(QuestionModel question, int choice) async {
    final bool correctChoice = _isSelectionCorrect(choice, question);
    final bool firstSelection = !_selectedAnswers.containsKey(question.id);

    setState(() {
      if (firstSelection && !correctChoice) {
        _madeMistakes.add(question.id);
      }
      _selectedAnswers[question.id] = choice;
    });

    if (firstSelection) {
      final bool recordedCorrect =
          !_madeMistakes.contains(question.id) && correctChoice;
      await ProgressRepository.instance.recordQuestionAnswer(
        licenseCode: widget.licenseCode,
        questionId: question.id,
        isCorrect: recordedCorrect,
      );
      _notifyProgressChanged();
    }
  }

  bool _isFavorite(QuestionModel question) {
    return _favoriteOverrides[question.id] ??
        ProgressRepository.instance.isQuestionFavorite(
          question.id,
          licenseCode: widget.licenseCode,
        );
  }

  Future<void> _toggleFavorite(QuestionModel question) async {
    final bool nextFav = !_isFavorite(question);
    if (nextFav) {
      HapticService.mediumImpact();
    } else {
      HapticService.lightImpact();
    }
    setState(() {
      _favoriteOverrides[question.id] = nextFav;
    });

    await ProgressRepository.instance.setFavorite(
      licenseCode: widget.licenseCode,
      questionId: question.id,
      isFavorite: nextFav,
      explanationHint: question.explanationPl,
    );
    _notifyProgressChanged();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final int total = widget.entries.length;
    final ExamTrapEntry currentEntry = widget.entries[_currentIndex];
    final QuestionModel current = currentEntry.question;
    final bool fav = _isFavorite(current);
    final bool hasAnswered = (_selectedAnswers[current.id] ?? 0) != 0;
    final bool isLast = _currentIndex >= total - 1;

    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 600.0);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leadingWidth: 60,
        leading: _TrapsBackButton(
          onPressed: () {
            HapticService.lightImpact();
            Navigator.of(context).pop();
          },
        ),
        titleSpacing: 4,
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              T.tf(
                'Pułapka {current} / {total}',
                {'current': _currentIndex + 1, 'total': total},
              ),
              style: AppTypography.titleMedium.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              T.t(currentEntry.trapType.labelPl),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('trap_solver_hint_button'),
            tooltip: T.t('Podpowiedź'),
            style: IconButton.styleFrom(
              backgroundColor: colors.warningSurface,
              foregroundColor: colors.warning,
            ),
            onPressed: () => showQuestionHintSheet(
              context,
              explanationPl: current.explanationPl,
              languageCode: _langCode,
              points: current.points,
              localizedExplanation: MultilingualQuestionExplanationService
                  .instance
                  .localizedExplanationFor(
                current,
                AppLanguage.fromCode(_langCode),
              ),
              trapHighlightText: currentEntry.trapReason,
            ),
            icon: const Icon(Icons.lightbulb_rounded, size: 21),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: T.t('Ulubione'),
            style: IconButton.styleFrom(
              backgroundColor: fav ? colors.errorSurface : colors.surfaceElevated,
              side: BorderSide(
                color: fav
                    ? colors.error.withValues(alpha: 0.45)
                    : colors.border,
              ),
            ),
            onPressed: () => _toggleFavorite(current),
            icon: Icon(
              fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: fav ? colors.error : colors.textSecondary,
            ),
          ),
          const SizedBox(width: 10),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_currentIndex + 1) / math.max(1, total),
            minHeight: 4,
            backgroundColor: colors.surfaceElevated,
            valueColor: AlwaysStoppedAnimation<Color>(colors.warning),
          ),
        ),
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: total,
        onPageChanged: (idx) {
          HapticService.selectionClick();
          setState(() => _currentIndex = idx);
        },
        itemBuilder: (context, index) {
          final entry = widget.entries[index];
          final q = entry.question;
          final int? selected = _selectedAnswers[q.id];
          final List<String> answers = q.getAnswers(_langCode);

          return Center(
            child: SizedBox(
              width: uiWidth,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  uiWidth * 0.04,
                  12,
                  uiWidth * 0.04,
                  28,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: ExamTrapBadge(
                        key: Key('exam_trap_badge_${q.id}'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ExamMediaViewer(
                      key: ValueKey('trap_media_${q.id}'),
                      mediaFileName: q.mediaFileName,
                      mediaType: q.mediaType,
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: uiWidth * 0.02,
                        vertical: 16,
                      ),
                      child: Text(
                        q.getQuestion(_langCode),
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyLarge.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w500,
                          height: 1.45,
                        ),
                      ),
                    ),
                    if (q.isYesNo)
                      YesNoAnswerBar(
                        selectedValue: selected,
                        correctAnswer: q.correctAnswer,
                        mode: AnswerMode.study,
                        onSelected: (choice) => _handleSelectAnswer(q, choice),
                      )
                    else
                      AbcAnswerList(
                        options: <String>[
                          answers.isNotEmpty ? answers[0] : '',
                          answers.length > 1 ? answers[1] : '',
                          answers.length > 2 ? answers[2] : '',
                        ],
                        selectedValue: selected,
                        correctAnswer: q.correctAnswer,
                        mode: AnswerMode.study,
                        onSelected: (choice) => _handleSelectAnswer(q, choice),
                      ),
                    ExamExplanationCard(
                      isVisible: selected != null,
                      isCorrect:
                          selected != null && _isSelectionCorrect(selected, q),
                      points: q.points,
                      correctAnswerLabel: q.correctAnswer,
                      explanationPl: q.explanationPl,
                      languageCode: _langCode,
                      localizedExplanation:
                          MultilingualQuestionExplanationService.instance
                              .localizedExplanationFor(
                        q,
                        AppLanguage.fromCode(_langCode),
                      ),
                      trapHighlightText: entry.trapReason,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '${T.t('Pytanie:')} #${q.id} • ${T.t(entry.trapType.labelPl)}',
                      textAlign: TextAlign.center,
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: colors.card,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: SizedBox(
              width: uiWidth,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  children: [
                    SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _currentIndex > 0
                            ? () {
                                HapticService.lightImpact();
                                _pageController.previousPage(
                                  duration: const Duration(milliseconds: 250),
                                  curve: Curves.easeOutCubic,
                                );
                              }
                            : null,
                        icon: const Icon(Icons.arrow_back_rounded, size: 17),
                        label: Text(T.t('Poprzednie')),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          key: const Key('trap_solver_next_button'),
                          onPressed: () {
                            HapticService.lightImpact();
                            if (isLast) {
                              Navigator.of(context).pop();
                            } else {
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeOutCubic,
                              );
                            }
                          },
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            backgroundColor: hasAnswered
                                ? (isLast ? colors.success : colors.primary)
                                : colors.surfaceElevated,
                            foregroundColor:
                                hasAnswered ? Colors.white : colors.textPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: Icon(
                            isLast
                                ? Icons.check_rounded
                                : Icons.arrow_forward_rounded,
                          ),
                          label: Text(
                            isLast
                                ? T.t('Zakończ trening')
                                : (hasAnswered
                                    ? T.t('Następna pułapka')
                                    : T.t('Pomiń')),
                            style: AppTypography.labelLarge.copyWith(
                              fontWeight: FontWeight.w700,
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
      ),
    );
  }
}

class _TrapsBackButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _TrapsBackButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return AppBackButton(onPressed: onPressed);
  }
}

class _TrapFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TrapFilterChip({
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
      onSelected: (_) {
        HapticService.selectionClick();
        onTap();
      },
      selectedColor: colors.warningSurface,
      backgroundColor: colors.surfaceElevated,
      side: BorderSide(
        color: selected ? colors.warning : colors.border,
      ),
      labelStyle: AppTypography.labelMedium.copyWith(
        color: selected ? colors.warning : colors.textSecondary,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      showCheckmark: false,
    );
  }
}

