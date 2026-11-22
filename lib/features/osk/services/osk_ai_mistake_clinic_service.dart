import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/signs/services/question_sign_linker_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider udostępniający singleton [OskAiMistakeClinicService].
final oskAiMistakeClinicServiceProvider = Provider<OskAiMistakeClinicService>(
  (ref) => OskAiMistakeClinicService.instance,
);

/// Tematyczna luka wiedzy zidentyfikowana przez Klinikę Błędów AI
/// na podstawie powtarzających się błędów kursanta w `ProgressRepository`.
enum OskKnowledgeGapTopic {
  tramPriority(
    id: 'tram_priority',
    gapTitle:
        'Mylisz uprawnienia tramwaju na skrzyżowaniu z sygnalizacją vs bez sygnalizacji',
    shortLabel: 'Tramwaje i sygnalizacja',
    twoSentenceRule:
        'Na skrzyżowaniu bez sygnalizacji i bez znaków pierwszeństwa (równorzędnym) tramwaj ma zawsze pierwszeństwo przed pojazdem szynowym i kołowym z prawej strony, nawet gdy skręca. Gdy działa sygnalizacja lub stoją znaki pierwszeństwa, tramwaj podlega im na równi z innymi kierującymi, z wyjątkiem opuszczania skrzyżowania na zielonym świetle przez skręcający pojazd kołowy, który musi ustąpić tramwajowi jadącemu na wprost.',
    defaultSignCodes: <String>['A-21', 'D-1', 'A-7', 'S-1'],
    keywords: <String>[
      'tramwaj',
      'szynow',
      'motornicz',
      'torowisk',
      'przystank',
      'wysep',
    ],
  ),
  speedLimitsAndTrailer(
    id: 'speed_limits_and_trailer',
    gapTitle: 'Limity prędkości pojazdu z przyczepą i w strefie zamieszkania',
    shortLabel: 'Prędkość i przyczepy',
    twoSentenceRule:
        'W strefie zamieszkania (D-40) obowiązuje limit 20 km/h przez całą dobę, a w obszarze zabudowanym (D-42) limit wynosi 50 km/h niezależnie od pory dnia i nocy. Zespół pojazdów lub samochód osobowy z przyczepą poza obszarem zabudowanym może jechać maksymalnie 70 km/h na drodze jednojezdniowej oraz 80 km/h na dwujezdniowej, ekspresowej i autostradzie.',
    defaultSignCodes: <String>['B-33', 'D-40', 'D-42', 'D-43'],
    keywords: <String>[
      'prędkoś',
      'km/h',
      'przyczep',
      'strefie zamieszkania',
      'strefa zamieszkania',
      'obszarze zabudowanym',
      'autostrad',
      'ekspresow',
    ],
  ),
  brokenPriorityAndYield(
    id: 'broken_priority_and_yield',
    gapTitle: 'Pierwszeństwo łamane, znaki STOP / Ustąp i skrzyżowania równorzędne',
    shortLabel: 'Pierwszeństwo i znaki',
    twoSentenceRule:
        'Na skrzyżowaniu o łamanym pierwszeństwie (T-6a/T-6c) zasada prawej ręki obowiązuje między dwoma pojazdami znajdującymi się jednocześnie na drodze z pierwszeństwem albo jednocześnie na drogach podporządkowanych. Znak B-20 (STOP) nakazuje bezwzględne zatrzymanie przed linią P-12 lub w miejscu zapewniającym widoczność, natomiast A-7 nakazuje ustąpić pierwszeństwa bez obowiązku zatrzymania, jeśli droga jest wolna.',
    defaultSignCodes: <String>['D-1', 'T-6a', 'A-7', 'B-20'],
    keywords: <String>[
      'pierwszeństw',
      'ustąp',
      'stop',
      'łaman',
      'równorzędn',
      'skrzyżowani',
      'skręcając',
      'prawej',
      'rondo',
      'okrężn',
    ],
  ),
  overtakingAndProhibitions(
    id: 'overtaking_and_prohibitions',
    gapTitle: 'Zakazy wyprzedzania, omijania i przekraczania linii ciągłych',
    shortLabel: 'Wyprzedzanie i zakazy',
    twoSentenceRule:
        'Wyprzedzanie jest bezwzględnie zabronione na przejściach dla pieszych, przejazdach rowerowych, przejazdach kolejowych oraz przy dojeżdżaniu do wierzchołka wzniesienia i na zakrętach oznaczonych znakami ostrzegawczymi. Znak B-25 zakazuje wyprzedzania pojazdów silnikowych wielośladowych (wolno wyprzedzić rower lub motocykl jednośladowy), a linia podwójna ciągła P-4 zakazuje jej najeżdżania i przekraczania.',
    defaultSignCodes: <String>['B-25', 'B-26', 'P-4', 'P-2'],
    keywords: <String>[
      'wyprzedza',
      'omija',
      'wymija',
      'podwójn',
      'linii ciągł',
      'linia ciągł',
      'wierzchoł',
      'zakręt',
    ],
  ),
  pedestriansAndCyclists(
    id: 'pedestrians_and_cyclists',
    gapTitle: 'Ochrona pieszych na przejściu, przejazdy rowerowe i strefa ruchu',
    shortLabel: 'Piesi i rowerzyści',
    twoSentenceRule:
        'Kierujący zbliżający się do przejścia dla pieszych ma obowiązek zmniejszyć prędkość i ustąpić pierwszeństwa pieszemu zarówno znajdującemu się na przejściu, jak i wchodzącemu na nie. Skręcając w drogę poprzeczną, musisz ustąpić pierwszeństwa pieszemu przechodzącemu przez jezdnię drogi, na którą wjeżdżasz, oraz rowerzyście jadącemu na wprost po przejeździe dla rowerzystów.',
    defaultSignCodes: <String>['D-6', 'D-6b', 'A-16', 'C-13'],
    keywords: <String>[
      'piesz',
      'przejści',
      'rower',
      'hulajnog',
      'chodnik',
      'niewidom',
      'dzieci',
      'przejazd dla rower',
    ],
  ),
  stoppingAndParking(
    id: 'stopping_and_parking',
    gapTitle: 'Różnice między zakazem zatrzymywania (B-36) a zakazem postoju (B-35)',
    shortLabel: 'Zatrzymanie i postój',
    twoSentenceRule:
        'Znak B-35 (jedna ukośna kreska) zabrania postoju powyżej 1 minuty, pozwalając na krótkie zatrzymanie do 1 minuty np. w celu wysadzenia pasażera, natomiast znak B-36 (skrzyżowane kreski) zabrania jakiegokolwiek unieruchomienia pojazdu niewynikającego z warunków ruchu. Oba zakazy obowiązują po tej stronie drogi, po której stoją (również na chodniku, chyba że tabliczka T-30 stanowi inaczej) i trwają do najbliższego skrzyżowania lub znaku odwołującego.',
    defaultSignCodes: <String>['B-36', 'B-35', 'B-39', 'D-18'],
    keywords: <String>[
      'zatrzym',
      'postoj',
      'postój',
      'parkowa',
      'chodniku',
      'skrzyżowania',
      'odległośc',
      '10 m',
      '15 m',
    ],
  ),
  railroadAndSignals(
    id: 'railroad_and_signals',
    gapTitle: 'Przejazdy kolejowe, warunkowa strzałka S-2 i pojazdy uprzywilejowane',
    shortLabel: 'Kolej i sygnalizacja S-2',
    twoSentenceRule:
        'Zielona strzałka na sygnalizatorze S-2 pozwala na skręt mimo czerwonego światła wyłącznie po uprzednim bezwzględnym zatrzymaniu pojazdu przed sygnalizatorem i ustąpieniu pierwszeństwa pieszym oraz pojazdom jadącym z innych kierunków. Na przejazd kolejowy z rogatkami lub sygnalizacją nie wolno wjeżdżać, gdy rogatki choćby zaczynają się opuszczać albo nie zostały całkowicie podniesione lub gdy za przejazdem nie ma miejsca do kontynuowania jazdy.',
    defaultSignCodes: <String>['S-2', 'G-3', 'G-1a', 'A-9'],
    keywords: <String>[
      'kolejow',
      'rogatk',
      'zapór',
      'strzałk',
      'sygnalizator',
      'czerwonym',
      'uprzywilejowan',
      'karet',
    ],
  ),
  technicalAndSafety(
    id: 'technical_and_safety',
    gapTitle: 'Światła pojazdu, wyposażenie obowiązkowe, alkohol i pierwsza pomoc',
    shortLabel: 'Światła, bezpieczeństwo i RKO',
    twoSentenceRule:
        'Światła przeciwmgłowe tylne wolno włączyć wyłącznie wtedy, gdy zmniejszona przejrzystość powietrza ogranicza widoczność poniżej 50 m, a po poprawie widoczności należy je natychmiast wyłączyć. W razie zatrzymania na autostradzie lub drodze ekspresowej trójkąt ostrzegawczy ustawia się w odległości 100 m za pojazdem, natomiast przy resuscytacji krążeniowo-oddechowej (RKO) dorosłego stosuje się sekwencję 30 uciśnięć na 2 oddechy.',
    defaultSignCodes: <String>['A-30', 'D-7', 'D-9', 'B-32'],
    keywords: <String>[
      'światł',
      'przeciwmgł',
      'trójkąt',
      'gaśnic',
      'opony',
      'bieżnik',
      'alkohol',
      'promil',
      'pierwsz',
      'rko',
      'ładunk',
      'pasy',
      'fotelik',
    ],
  );

  final String id;
  final String gapTitle;
  final String shortLabel;
  final String twoSentenceRule;
  final List<String> defaultSignCodes;
  final List<String> keywords;

  const OskKnowledgeGapTopic({
    required this.id,
    required this.gapTitle,
    required this.shortLabel,
    required this.twoSentenceRule,
    required this.defaultSignCodes,
    required this.keywords,
  });
}

/// Karta diagnostyczna pojedynczej luki wiedzy wygenerowana przez Klinikę Błędów AI.
@immutable
class OskMistakeGapCard {
  final String id;
  final int rank;
  final OskKnowledgeGapTopic topic;
  final String headline;
  final String diagnosisSummary;
  final String twoSentenceRule;
  final List<String> signCodes;
  final List<int> mistakeQuestionIds;
  final int totalMistakeWeight;
  final List<QuestionModel> verificationQuestions;
  final int estimatedWordPointGain;
  final bool isCured;

  const OskMistakeGapCard({
    required this.id,
    required this.rank,
    required this.topic,
    required this.headline,
    required this.diagnosisSummary,
    required this.twoSentenceRule,
    required this.signCodes,
    required this.mistakeQuestionIds,
    required this.totalMistakeWeight,
    required this.verificationQuestions,
    this.estimatedWordPointGain = 4,
    this.isCured = false,
  });

  OskMistakeGapCard copyWith({
    bool? isCured,
  }) {
    return OskMistakeGapCard(
      id: id,
      rank: rank,
      topic: topic,
      headline: headline,
      diagnosisSummary: diagnosisSummary,
      twoSentenceRule: twoSentenceRule,
      signCodes: signCodes,
      mistakeQuestionIds: mistakeQuestionIds,
      totalMistakeWeight: totalMistakeWeight,
      verificationQuestions: verificationQuestions,
      estimatedWordPointGain: estimatedWordPointGain,
      isCured: isCured ?? this.isCured,
    );
  }
}

/// Pełny raport diagnostyczny wygenerowany dla kursanta przez Klinikę Błędów AI.
@immutable
class OskClinicDiagnosisReport {
  final String licenseCode;
  final int totalMistakesAnalyzed;
  final int totalUnresolvedQuestions;
  final List<OskMistakeGapCard> gapCards;
  final Set<String> curedGapIds;
  final int projectedWordBonusPoints;
  final DateTime generatedAt;

  const OskClinicDiagnosisReport({
    required this.licenseCode,
    required this.totalMistakesAnalyzed,
    required this.totalUnresolvedQuestions,
    required this.gapCards,
    required this.curedGapIds,
    required this.projectedWordBonusPoints,
    required this.generatedAt,
  });

  int get curedCount => gapCards.where((card) => card.isCured).length;
}

/// Serwis „Klinika Błędów AI” analizujący błędy kursanta z [ProgressRepository]
/// oraz generujący spersonalizowane Karty Diagnostyczne Luk Wiedzy z 3-minutową
/// Terapią Naprawczą (zasada prawna w 2 zdaniach + SVG + 5 pytań weryfikacyjnych
/// + odznaka +4 pkt do prognozowanego wyniku w WORD).
class OskAiMistakeClinicService extends ChangeNotifier {
  static const int verificationQuizLength = 5;
  static const int passThreshold = 4;
  static const int wordPointsPerGap = 4;

  static String _curedPrefsKey(String licenseCode) =>
      'osk_mistake_clinic_cured_v1_${UserProgressModel.normalizeLicenseCode(licenseCode)}';

  static final OskAiMistakeClinicService instance =
      OskAiMistakeClinicService._internal();

  factory OskAiMistakeClinicService() => instance;

  OskAiMistakeClinicService._internal()
      : _progressRepository = ProgressRepository.instance,
        _questionRepository = QuestionRepository.instance,
        _signLinkerService = QuestionSignLinkerService.instance;

  /// Izolowany konstruktor do testów jednostkowych i widżetowych.
  @visibleForTesting
  OskAiMistakeClinicService.withDependencies({
    required ProgressRepository progressRepository,
    required QuestionRepository questionRepository,
    QuestionSignLinkerService? signLinkerService,
    SharedPreferences? prefs,
  })  : _progressRepository = progressRepository,
        _questionRepository = questionRepository,
        _signLinkerService =
            signLinkerService ?? QuestionSignLinkerService.instance,
        _prefs = prefs;

  final ProgressRepository _progressRepository;
  final QuestionRepository _questionRepository;
  final QuestionSignLinkerService _signLinkerService;

  SharedPreferences? _prefs;
  final Map<String, Set<String>> _curedGapIdsByLicense = <String, Set<String>>{};

  /// Ładuje z [SharedPreferences] listę wyleczonych luk wiedzy dla danej kategorii.
  Future<void> ensureInitialized({
    required String licenseCode,
    SharedPreferences? prefs,
  }) async {
    if (prefs != null) {
      _prefs = prefs;
    } else {
      _prefs ??= await SharedPreferences.getInstance();
    }
    final normalized = UserProgressModel.normalizeLicenseCode(licenseCode);
    if (_curedGapIdsByLicense.containsKey(normalized) && prefs == null) {
      return;
    }
    final raw = _prefs?.getString(_curedPrefsKey(normalized));
    if (raw == null || raw.isEmpty) {
      _curedGapIdsByLicense[normalized] = <String>{};
      return;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List<dynamic>) {
        _curedGapIdsByLicense[normalized] =
            decoded.map((e) => e.toString()).toSet();
      } else {
        _curedGapIdsByLicense[normalized] = <String>{};
      }
    } catch (_) {
      _curedGapIdsByLicense[normalized] = <String>{};
    }
  }

  /// Zwraca aktualny zbiór wyleczonych luk wiedzy dla kategorii [licenseCode].
  Set<String> getCuredGapIds(String licenseCode) {
    final normalized = UserProgressModel.normalizeLicenseCode(licenseCode);
    return Set<String>.unmodifiable(
      _curedGapIdsByLicense[normalized] ?? const <String>{},
    );
  }

  /// Diagnozuje powtarzające się schematy błędów kursanta z [ProgressRepository]
  /// i grupuje je w maksymalnie [maxGaps] Kart Diagnostycznych Luk Wiedzy.
  OskClinicDiagnosisReport diagnoseGaps({
    required String licenseCode,
    int maxGaps = 5,
    DateTime? now,
  }) {
    final normalizedLicense = UserProgressModel.normalizeLicenseCode(licenseCode);
    final Map<int, QuestionProgress> progressMap =
        _progressRepository.getProgressMapForLicense(normalizedLicense);

    final List<({QuestionModel question, QuestionProgress progress})> mistakes =
        <({QuestionModel question, QuestionProgress progress})>[];

    int totalMistakesWeight = 0;
    int totalUnresolved = 0;

    for (final entry in progressMap.entries) {
      final p = entry.value;
      if (p.mistakeCount <= 0 && p.status != QuestionStatus.wrong) {
        continue;
      }
      final q = _questionRepository.getQuestionById(entry.key);
      if (q == null) continue;
      final int weight = p.mistakeCount > 0 ? p.mistakeCount : 1;
      totalMistakesWeight += weight;
      if (p.status == QuestionStatus.wrong) {
        totalUnresolved++;
      }
      mistakes.add((question: q, progress: p));
    }

    if (mistakes.isEmpty) {
      final cured = getCuredGapIds(normalizedLicense);
      return OskClinicDiagnosisReport(
        licenseCode: normalizedLicense,
        totalMistakesAnalyzed: 0,
        totalUnresolvedQuestions: 0,
        gapCards: const <OskMistakeGapCard>[],
        curedGapIds: cured,
        projectedWordBonusPoints: cured.length * wordPointsPerGap,
        generatedAt: now ?? DateTime.now(),
      );
    }

    final Map<OskKnowledgeGapTopic,
            List<({QuestionModel question, QuestionProgress progress})>>
        grouped = <OskKnowledgeGapTopic,
            List<({QuestionModel question, QuestionProgress progress})>>{};

    for (final item in mistakes) {
      final topic = classifyQuestionTopic(item.question);
      grouped
          .putIfAbsent(
            topic,
            () => <({QuestionModel question, QuestionProgress progress})>[],
          )
          .add(item);
    }

    final List<
            MapEntry<OskKnowledgeGapTopic,
                List<({QuestionModel question, QuestionProgress progress})>>>
        sortedBuckets = grouped.entries.toList()
          ..sort((a, b) {
            final int weightA = _bucketWeight(a.value);
            final int weightB = _bucketWeight(b.value);
            final int weightCmp = weightB.compareTo(weightA);
            if (weightCmp != 0) return weightCmp;
            final int countCmp = b.value.length.compareTo(a.value.length);
            if (countCmp != 0) return countCmp;
            return a.key.index.compareTo(b.key.index);
          });

    final Set<String> curedIds = getCuredGapIds(normalizedLicense);
    final List<OskMistakeGapCard> cards = <OskMistakeGapCard>[];

    final int limit = maxGaps.clamp(1, OskKnowledgeGapTopic.values.length);
    for (int i = 0; i < sortedBuckets.length && i < limit; i++) {
      final entry = sortedBuckets[i];
      final OskKnowledgeGapTopic topic = entry.key;
      final bucket = List<({QuestionModel question, QuestionProgress progress})>.from(
        entry.value,
      )..sort((a, b) {
          final int wA = a.progress.mistakeCount > 0 ? a.progress.mistakeCount : 1;
          final int wB = b.progress.mistakeCount > 0 ? b.progress.mistakeCount : 1;
          final int wCmp = wB.compareTo(wA);
          if (wCmp != 0) return wCmp;
          return a.question.id.compareTo(b.question.id);
        });

      final int rank = i + 1;
      final int bucketWeight = _bucketWeight(bucket);
      final List<int> mistakeIds =
          bucket.map((e) => e.question.id).toList(growable: false);

      final List<String> signs = _collectSignCodesForBucket(topic, bucket);
      final List<QuestionModel> verificationQuestions =
          _buildVerificationQuestions(
        topic: topic,
        licenseCode: normalizedLicense,
        priorityMistakes: bucket.map((e) => e.question).toList(growable: false),
      );

      final bool isCured = curedIds.contains(topic.id);

      cards.add(
        OskMistakeGapCard(
          id: topic.id,
          rank: rank,
          topic: topic,
          headline: 'Wykryto lukę #$rank: ${topic.gapTitle}',
          diagnosisSummary:
              'Wykryto ${bucket.length} błędnych pytań (łącznie $bucketWeight pomyłek) w tym schemacie.',
          twoSentenceRule: topic.twoSentenceRule,
          signCodes: signs,
          mistakeQuestionIds: mistakeIds,
          totalMistakeWeight: bucketWeight,
          verificationQuestions: verificationQuestions,
          estimatedWordPointGain: wordPointsPerGap,
          isCured: isCured,
        ),
      );
    }

    return OskClinicDiagnosisReport(
      licenseCode: normalizedLicense,
      totalMistakesAnalyzed: totalMistakesWeight,
      totalUnresolvedQuestions: totalUnresolved,
      gapCards: List<OskMistakeGapCard>.unmodifiable(cards),
      curedGapIds: curedIds,
      projectedWordBonusPoints: curedIds.length * wordPointsPerGap,
      generatedAt: now ?? DateTime.now(),
    );
  }

  /// Klasyfikuje pojedyncze pytanie do najbardziej adekwatnej luki wiedzy.
  OskKnowledgeGapTopic classifyQuestionTopic(QuestionModel question) {
    final String combinedText =
        '${question.questionText['pl'] ?? ''} ${question.explanationPl} ${question.thematicCategory}'
            .toLowerCase();

    // Specyficzne domeny o wysokiej jednoznaczności (tramwaj, przejazd kolejowy,
    // strefa zamieszkania/przyczepa) mają pierwszeństwo przed ogólnym pierwszeństwem.
    if (combinedText.contains('tramwaj') ||
        combinedText.contains('motornicz') ||
        combinedText.contains('torowisk')) {
      return OskKnowledgeGapTopic.tramPriority;
    }
    if (combinedText.contains('kolejow') ||
        combinedText.contains('rogatk') ||
        combinedText.contains('zapór')) {
      return OskKnowledgeGapTopic.railroadAndSignals;
    }

    int bestScore = -1;
    OskKnowledgeGapTopic bestTopic = OskKnowledgeGapTopic.brokenPriorityAndYield;

    for (final topic in OskKnowledgeGapTopic.values) {
      int score = 0;
      for (final keyword in topic.keywords) {
        if (combinedText.contains(keyword)) {
          score += 2;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        bestTopic = topic;
      }
    }

    if (bestScore <= 0) {
      final cat = question.thematicCategory.toLowerCase();
      if (cat.contains('prędko') || cat.contains('hamowan')) {
        return OskKnowledgeGapTopic.speedLimitsAndTrailer;
      }
      if (cat.contains('piesz') || cat.contains('rower')) {
        return OskKnowledgeGapTopic.pedestriansAndCyclists;
      }
      if (cat.contains('wyprzedz') || cat.contains('manewr')) {
        return OskKnowledgeGapTopic.overtakingAndProhibitions;
      }
      if (cat.contains('postoj') || cat.contains('zatrzym')) {
        return OskKnowledgeGapTopic.stoppingAndParking;
      }
      if (cat.contains('kolej') || cat.contains('sygnal')) {
        return OskKnowledgeGapTopic.railroadAndSignals;
      }
      if (cat.contains('światł') ||
          cat.contains('pomoc') ||
          cat.contains('budow') ||
          cat.contains('eksploat')) {
        return OskKnowledgeGapTopic.technicalAndSafety;
      }
    }

    return bestTopic;
  }

  int _bucketWeight(
    List<({QuestionModel question, QuestionProgress progress})> items,
  ) {
    int sum = 0;
    for (final item in items) {
      sum += item.progress.mistakeCount > 0 ? item.progress.mistakeCount : 1;
    }
    return sum;
  }

  List<String> _collectSignCodesForBucket(
    OskKnowledgeGapTopic topic,
    List<({QuestionModel question, QuestionProgress progress})> bucket,
  ) {
    final Set<String> codes = <String>{...topic.defaultSignCodes};
    for (final item in bucket.take(5)) {
      final linked = _signLinkerService.findRelatedSignsForQuestion(
        item.question,
        maxResults: 2,
      );
      for (final sign in linked) {
        codes.add(sign.code);
        if (codes.length >= 5) break;
      }
      if (codes.length >= 5) break;
    }
    return List<String>.unmodifiable(codes.take(5));
  }

  List<QuestionModel> _buildVerificationQuestions({
    required OskKnowledgeGapTopic topic,
    required String licenseCode,
    required List<QuestionModel> priorityMistakes,
  }) {
    final List<QuestionModel> selected = <QuestionModel>[];
    final Set<int> usedIds = <int>{};

    for (final q in priorityMistakes) {
      if (usedIds.add(q.id)) {
        selected.add(q);
        if (selected.length >= verificationQuizLength) {
          return List<QuestionModel>.unmodifiable(selected);
        }
      }
    }

    final List<QuestionModel> licensePool =
        _questionRepository.getAllQuestionsForLicense(licenseCode);
    final List<QuestionModel> fallbackPool = licensePool.isNotEmpty
        ? licensePool
        : _questionRepository.allQuestions;

    for (final q in fallbackPool) {
      if (usedIds.contains(q.id)) continue;
      if (classifyQuestionTopic(q) == topic) {
        usedIds.add(q.id);
        selected.add(q);
        if (selected.length >= verificationQuizLength) {
          return List<QuestionModel>.unmodifiable(selected);
        }
      }
    }

    // Jeśli w wyizolowanej bazie (np. w teście) jest mniej pytań z tego tematu,
    // dobierz inne pytania z puli do 5 sztuk, aby seria weryfikacyjna była kompletna.
    for (final q in fallbackPool) {
      if (usedIds.add(q.id)) {
        selected.add(q);
        if (selected.length >= verificationQuizLength) {
          break;
        }
      }
    }

    return List<QuestionModel>.unmodifiable(selected);
  }

  /// Zapisuje odpowiedź kursanta na pytanie weryfikacyjne w Kroku 2 Terapii.
  Future<void> recordVerificationAnswer({
    required String licenseCode,
    required int questionId,
    required bool isCorrect,
  }) {
    return _progressRepository.recordQuestionAnswer(
      licenseCode: licenseCode,
      questionId: questionId,
      isCorrect: isCorrect,
    );
  }

  /// Oznacza lukę wiedzy jako wyeliminowaną po zdaniu 5 pytań weryfikacyjnych
  /// i utrwala odznakę w `SharedPreferences`.
  Future<void> markGapCured({
    required String gapId,
    required String licenseCode,
  }) async {
    final normalized = UserProgressModel.normalizeLicenseCode(licenseCode);
    final current = _curedGapIdsByLicense.putIfAbsent(
      normalized,
      () => <String>{},
    );
    final bool changed = current.add(gapId);
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setString(
      _curedPrefsKey(normalized),
      jsonEncode(current.toList()..sort()),
    );
    if (changed) {
      notifyListeners();
    }
  }

  /// Czyści zapisane odznaki wyleczonych luk dla danej kategorii (np. przy resecie).
  Future<void> resetCuredGaps({required String licenseCode}) async {
    final normalized = UserProgressModel.normalizeLicenseCode(licenseCode);
    _curedGapIdsByLicense[normalized] = <String>{};
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.remove(_curedPrefsKey(normalized));
    notifyListeners();
  }
}
