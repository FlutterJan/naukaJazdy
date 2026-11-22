import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/models/ai_instructor_models.dart';

/// Wpis reguły mapującej frazę kluczową z treści pytania / wyjaśnienia
/// na uporządkowaną listę oficjalnych kodów polskich znaków drogowych.
@immutable
class _KeywordSignRule {
  final List<String> keywords;
  final List<String> signCodes;
  final int baseWeight;

  const _KeywordSignRule({
    required this.keywords,
    required this.signCodes,
    this.baseWeight = 60,
  });
}

/// Kandydat z obliczonym wynikiem trafności (scoring) przed sortowaniem.
class _ScoredSignCandidate {
  final RoadSignModel sign;
  int score = 0;
  bool hasExplicitCodeMatch = false;
  bool matchesThematicCategory = false;
  int firstMatchOrder = 0;

  _ScoredSignCandidate(this.sign);
}

/// Serwis automatycznie wykrywający oficjalne polskie znaki drogowe
/// powiązane z pytaniem egzaminacyjnym WORD na podstawie treści pytania,
/// oficjalnego wyjaśnienia, wariantów odpowiedzi oraz działu tematycznego.
class QuestionSignLinkerService {
  static final QuestionSignLinkerService instance =
      QuestionSignLinkerService._internal(RoadSignRepository.instance);

  final RoadSignRepository _repository;

  QuestionSignLinkerService._internal(this._repository);

  /// Konstruktor do testów jednostkowych z wyizolowanym repozytorium znaków.
  @visibleForTesting
  QuestionSignLinkerService.withRepository(this._repository);

  /// Wyrażenie dopasowujące oficjalne kody znaków drogowych w tekście
  /// (np. `A-7`, `B-20`, `D-1`, `T-6a`, `S-2`, `P-4`, `C-12`, `AT-1`, `BT-1`).
  static final RegExp _explicitCodeRegex = RegExp(
    r'(?<![A-Za-z0-9])([A-GTPS]|AT|BT)-(\d{1,2}[a-zA-Z]?)(?![A-Za-z0-9])',
    caseSensitive: false,
  );

  /// Reguły słów kluczowych rozpoznające znaki nawet wtedy, gdy w treści
  /// pytania lub wyjaśnienia nie podano jawnie kodu znaku.
  static const List<_KeywordSignRule> _keywordRules = <_KeywordSignRule>[
    _KeywordSignRule(
      keywords: <String>[
        'strefa zamieszkania',
        'strefy zamieszkania',
        'strefę zamieszkania',
        'strefie zamieszkania',
      ],
      signCodes: <String>['D-40', 'D-41'],
      baseWeight: 72,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'ustąp pierwszeństwa',
        'ustąpienia pierwszeństwa',
        'ustąpić pierwszeństwa',
      ],
      signCodes: <String>['A-7'],
      baseWeight: 70,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'znak stop',
        'znaku stop',
        'znakiem stop',
        'bezwzględnego zatrzymania',
        'obowiązek zatrzymania',
      ],
      signCodes: <String>['B-20'],
      baseWeight: 74,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'łamane pierwszeństwo',
        'łamanego pierwszeństwa',
        'łamany przebieg',
        'przebieg drogi z pierwszeństwem',
      ],
      signCodes: <String>['T-6a', 'T-6c', 'D-1', 'A-7'],
      baseWeight: 74,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'droga z pierwszeństwem',
        'drogą z pierwszeństwem',
        'drogi z pierwszeństwem',
      ],
      signCodes: <String>['D-1', 'D-2'],
      baseWeight: 66,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'linia podwójna ciągła',
        'linii podwójnej ciągłej',
        'linię podwójną ciągłą',
        'podwójna linia ciągła',
        'podwójnej linii ciągłej',
        'podwójną linię ciągłą',
      ],
      signCodes: <String>['P-4'],
      baseWeight: 76,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'linia pojedyncza ciągła',
        'linii pojedynczej ciągłej',
        'pojedyncza linia ciągła',
      ],
      signCodes: <String>['P-2'],
      baseWeight: 68,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'linia jednostronnie przekraczalna',
        'linii jednostronnie przekraczalnej',
      ],
      signCodes: <String>['P-3'],
      baseWeight: 70,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'linia przerywana',
        'linii przerywanej',
        'linię przerywaną',
      ],
      signCodes: <String>['P-1a', 'P-1b'],
      baseWeight: 60,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'zielona strzałka',
        'zieloną strzałką',
        'zielonej strzałki',
        'zielonej strzałce',
        'warunkowy skręt',
        'warunkowego skrętu',
        'warunkowo skręcić',
        'sygnalizator s-2',
        'sygnał s-2',
      ],
      signCodes: <String>['S-2'],
      baseWeight: 78,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'sygnalizator kierunkowy',
        'sygnalizatora kierunkowego',
        'sygnał kierunkowy',
        'bezkolizyjny skręt',
      ],
      signCodes: <String>['S-3'],
      baseWeight: 70,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'sygnalizator ogólny',
        'sygnalizator s-1',
        'światło czerwone i żółte',
        'czerwone światło na sygnalizatorze',
      ],
      signCodes: <String>['S-1'],
      baseWeight: 58,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'ruch okrężny',
        'ruchu okrężnym',
        'ruchu okrężnego',
        'na rondzie',
        'przed rondem',
        'wjeżdżając na rondo',
        'opuszczając rondo',
        'skrzyżowaniu o ruchu okrężnym',
        'rondo',
      ],
      signCodes: <String>['C-12', 'A-8'],
      baseWeight: 74,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'przejazd kolejowy',
        'przejeździe kolejowym',
        'przejazdem kolejowym',
        'przejazdu kolejowego',
        'krzyż św. andrzeja',
        'krzyż świętego andrzeja',
        'rogatki',
        'zapory kolejowe',
      ],
      signCodes: <String>['G-3', 'A-9', 'A-10', 'G-4'],
      baseWeight: 74,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'zakaz zatrzymywania',
        'zakazu zatrzymywania',
      ],
      signCodes: <String>['B-36'],
      baseWeight: 74,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'zakaz postoju',
        'zakazu postoju',
      ],
      signCodes: <String>['B-35'],
      baseWeight: 72,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'zakaz wyprzedzania',
        'zakazu wyprzedzania',
      ],
      signCodes: <String>['B-25', 'B-26'],
      baseWeight: 70,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'zakaz skręcania w lewo',
        'zakaz skrętu w lewo',
      ],
      signCodes: <String>['B-21'],
      baseWeight: 72,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'zakaz skręcania w prawo',
        'zakaz skrętu w prawo',
      ],
      signCodes: <String>['B-22'],
      baseWeight: 72,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'zakaz zawracania',
        'zakazu zawracania',
      ],
      signCodes: <String>['B-23', 'B-24'],
      baseWeight: 72,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'zakaz wjazdu',
        'zakazu wjazdu',
      ],
      signCodes: <String>['B-2'],
      baseWeight: 68,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'zakaz ruchu',
        'zakazu ruchu',
      ],
      signCodes: <String>['B-1'],
      baseWeight: 68,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'ograniczenie prędkości',
        'ograniczenia prędkości',
        'znakiem ograniczającym prędkość',
      ],
      signCodes: <String>['B-33', 'B-34'],
      baseWeight: 64,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'strefa ruchu',
        'strefy ruchu',
        'strefie ruchu',
      ],
      signCodes: <String>['D-52', 'D-53'],
      baseWeight: 70,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'obszar zabudowany',
        'obszaru zabudowanego',
        'obszarze zabudowanym',
      ],
      signCodes: <String>['D-42', 'D-43'],
      baseWeight: 64,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'droga jednokierunkowa',
        'drodze jednokierunkowej',
        'drogi jednokierunkowej',
      ],
      signCodes: <String>['D-3'],
      baseWeight: 66,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'droga ekspresowa',
        'drodze ekspresowej',
        'drogi ekspresowej',
      ],
      signCodes: <String>['D-7', 'D-8'],
      baseWeight: 64,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'autostrada',
        'autostradzie',
        'autostrady',
        'autostradę',
      ],
      signCodes: <String>['D-9', 'D-10'],
      baseWeight: 62,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'przejście dla pieszych',
        'przejściu dla pieszych',
        'przejścia dla pieszych',
      ],
      signCodes: <String>['D-6', 'P-10', 'A-16'],
      baseWeight: 62,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'przejazd dla rowerzystów',
        'przejeździe dla rowerzystów',
        'droga dla rowerów',
        'drodze dla rowerów',
      ],
      signCodes: <String>['D-6a', 'C-13', 'P-11'],
      baseWeight: 64,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'skrzyżowanie równorzędne',
        'skrzyżowaniu równorzędnym',
      ],
      signCodes: <String>['A-5'],
      baseWeight: 66,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'pierwszeństwo dla nadjeżdżających',
        'zwężonym odcinku',
        'zwężenie jezdni',
      ],
      signCodes: <String>['B-31', 'D-5'],
      baseWeight: 64,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'próg zwalniający',
        'progu zwalniającym',
      ],
      signCodes: <String>['A-11a'],
      baseWeight: 64,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'śliska jezdnia',
        'śliskiej jezdni',
      ],
      signCodes: <String>['A-15'],
      baseWeight: 60,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'przejazd tramwajowy',
        'przejeździe tramwajowym',
        'torowisko tramwajowe',
      ],
      signCodes: <String>['A-21', 'BT-1'],
      baseWeight: 62,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'pas ruchu dla autobusów',
        'buspas',
        'buspasie',
      ],
      signCodes: <String>['D-11', 'D-12', 'P-22'],
      baseWeight: 64,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'powierzchnia wyłączona',
        'powierzchni wyłączonej',
      ],
      signCodes: <String>['P-21'],
      baseWeight: 68,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'linia bezwzględnego zatrzymania',
        'linia warunkowego zatrzymania',
      ],
      signCodes: <String>['P-12', 'P-13'],
      baseWeight: 66,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'strefa płatnego parkowania',
        'miejscu przeznaczonym do parkowania',
      ],
      signCodes: <String>['D-44', 'D-18'],
      baseWeight: 60,
    ),
    _KeywordSignRule(
      keywords: <String>[
        'w tunelu',
        'tunel',
      ],
      signCodes: <String>['D-37', 'D-38'],
      baseWeight: 56,
    ),
  ];

  /// Zwraca uporządkowaną listę maksymalnie [maxResults] (domyślnie 4)
  /// znaków drogowych z repozytorium najbardziej powiązanych z [question].
  List<RoadSignModel> findRelatedSignsForQuestion(
    QuestionModel question, {
    String languageCode = 'pl',
    int maxResults = 4,
  }) {
    final String primaryText = question.getQuestion(languageCode);
    final String plText = question.getQuestion('pl');
    final String combinedQuestion = primaryText == plText
        ? plText
        : '$plText $primaryText';

    final List<String> combinedAnswers = <String>{
      ...question.getAnswers('pl'),
      ...question.getAnswers(languageCode),
    }.toList(growable: false);

    return findRelatedSigns(
      questionText: combinedQuestion,
      explanationPl: question.explanationPl,
      thematicCategory: question.thematicCategory,
      answers: combinedAnswers,
      maxResults: maxResults,
    );
  }

  /// Zwraca powiązane znaki dla kontekstu przekazanego do AI Instruktora WORD.
  List<RoadSignModel> findRelatedSignsForAiContext(
    AiQuestionContext context, {
    int maxResults = 4,
  }) {
    final String plQuestion = context.questionTextPl ?? '';
    final String combinedQuestion = plQuestion.isEmpty ||
            plQuestion == context.questionText
        ? context.questionText
        : '$plQuestion ${context.questionText}';

    final List<String> combinedAnswers = <String>{
      ...context.optionsPl,
      ...context.answerOptions,
    }.toList(growable: false);

    return findRelatedSigns(
      questionText: combinedQuestion,
      explanationPl: context.explanationPl,
      thematicCategory: context.thematicCategory,
      answers: combinedAnswers,
      maxResults: maxResults,
    );
  }

  /// Główna metoda analizująca treść pytania, wyjaśnienie, odpowiedzi i dział.
  List<RoadSignModel> findRelatedSigns({
    required String questionText,
    String explanationPl = '',
    String thematicCategory = '',
    List<String> answers = const <String>[],
    int maxResults = 4,
  }) {
    if (maxResults <= 0 || _repository.allSigns.isEmpty) {
      return const <RoadSignModel>[];
    }

    final String qLower = questionText.toLowerCase();
    final String expLower = explanationPl.toLowerCase();
    final String ansLower = answers.join(' ').toLowerCase();
    final String combinedLower = '$qLower $expLower $ansLower';

    if (combinedLower.trim().isEmpty) {
      return const <RoadSignModel>[];
    }

    final Set<String> expectedSignCategories =
        _resolveExpectedSignCategories(thematicCategory);

    final Map<String, _ScoredSignCandidate> candidates =
        <String, _ScoredSignCandidate>{};
    int matchCounter = 0;

    void addScore({
      required String code,
      required int points,
      bool isExplicitCode = false,
    }) {
      final RoadSignModel? sign = _repository.getSignByCode(code);
      if (sign == null) return;

      final String key = sign.code.trim().toUpperCase();
      final _ScoredSignCandidate candidate = candidates.putIfAbsent(
        key,
        () {
          final created = _ScoredSignCandidate(sign);
          created.firstMatchOrder = matchCounter++;
          if (expectedSignCategories.contains(sign.category)) {
            created.matchesThematicCategory = true;
            created.score += 18;
          }
          return created;
        },
      );

      candidate.score += points;
      if (isExplicitCode) {
        candidate.hasExplicitCodeMatch = true;
      }
    }

    // 1. Jawne kody znaków (najwyższy priorytet, osobna waga dla pytania/wyjaśnienia/odpowiedzi).
    _extractExplicitCodes(
      questionText,
      basePoints: 120,
      onFound: (code, pts) =>
          addScore(code: code, points: pts, isExplicitCode: true),
    );
    _extractExplicitCodes(
      explanationPl,
      basePoints: 95,
      onFound: (code, pts) =>
          addScore(code: code, points: pts, isExplicitCode: true),
    );
    _extractExplicitCodes(
      answers.join(' '),
      basePoints: 75,
      onFound: (code, pts) =>
          addScore(code: code, points: pts, isExplicitCode: true),
    );

    // 2. Rozpoznawanie po słowach kluczowych i frazach egzaminacyjnych.
    for (final rule in _keywordRules) {
      int rulePoints = 0;
      for (final keyword in rule.keywords) {
        if (qLower.contains(keyword)) {
          rulePoints = rule.baseWeight + 20;
          break;
        }
        if (expLower.contains(keyword)) {
          rulePoints = rule.baseWeight + 10;
          break;
        }
        if (ansLower.contains(keyword)) {
          rulePoints = rule.baseWeight;
          break;
        }
      }
      if (rulePoints <= 0) continue;

      for (int i = 0; i < rule.signCodes.length; i++) {
        final int rankPenalty = i * 6;
        addScore(
          code: rule.signCodes[i],
          points: (rulePoints - rankPenalty).clamp(15, 200),
        );
      }
    }

    // 3. Bezpośrednie dopasowanie pełnych nazw znaków z bazy JSON (długość >= 8),
    // jeśli dotąd nie mamy wystarczającej liczby trafień.
    if (candidates.length < maxResults) {
      for (final sign in _repository.allSigns) {
        final String nameLower = sign.namePl.trim().toLowerCase();
        if (nameLower.length < 8) continue;
        if (qLower.contains(nameLower)) {
          addScore(code: sign.code, points: 55);
        } else if (expLower.contains(nameLower)) {
          addScore(code: sign.code, points: 45);
        }
      }
    }

    if (candidates.isEmpty) {
      return const <RoadSignModel>[];
    }

    final List<_ScoredSignCandidate> sorted = candidates.values.toList()
      ..sort((a, b) {
        if (a.hasExplicitCodeMatch != b.hasExplicitCodeMatch) {
          return a.hasExplicitCodeMatch ? -1 : 1;
        }
        if (b.score != a.score) {
          return b.score.compareTo(a.score);
        }
        if (a.matchesThematicCategory != b.matchesThematicCategory) {
          return a.matchesThematicCategory ? -1 : 1;
        }
        return a.firstMatchOrder.compareTo(b.firstMatchOrder);
      });

    return List<RoadSignModel>.unmodifiable(
      sorted.take(maxResults).map((c) => c.sign),
    );
  }

  void _extractExplicitCodes(
    String text, {
    required int basePoints,
    required void Function(String code, int points) onFound,
  }) {
    if (text.trim().isEmpty) return;
    for (final match in _explicitCodeRegex.allMatches(text)) {
      final String prefix = (match.group(1) ?? '').toUpperCase();
      final String suffix = (match.group(2) ?? '').toLowerCase();
      if (prefix.isEmpty || suffix.isEmpty) continue;
      onFound('$prefix-$suffix', basePoints);
    }
  }

  /// Mapuje nazwę działu z `1..22.csv` na identyfikatory kategorii znaków w JSON.
  static Set<String> _resolveExpectedSignCategories(String thematicCategory) {
    final String lower = thematicCategory.trim().toLowerCase();
    if (lower.isEmpty) return const <String>{};

    final Set<String> result = <String>{};
    if (lower.contains('ostrzegaw')) result.add('warning');
    if (lower.contains('zakaz')) result.add('prohibition');
    if (lower.contains('nakaz')) result.add('mandatory');
    if (lower.contains('informacyj')) result.add('information');
    if (lower.contains('poziom')) result.add('horizontal');
    if (lower.contains('sygnal')) result.add('traffic_lights');
    if (lower.contains('pierwsze')) {
      result.addAll(const <String>['warning', 'prohibition', 'information', 'plates']);
    }
    return result;
  }
}
