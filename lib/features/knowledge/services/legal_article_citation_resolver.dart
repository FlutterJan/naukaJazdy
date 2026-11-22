import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';

/// Wynik dopasowania podstawy prawnej dla pytania egzaminacyjnego WORD
/// zgodnie z Ustawą – Prawo o ruchu drogowym (Dz.U. 2024/2026)
/// oraz Rozporządzeniem w sprawie znaków i sygnałów drogowych.
@immutable
class LegalCitation {
  /// Pełne, oficjalne wskazanie przepisu (np. `Art. 24 ust. 7 pkt 3 Ustawy – Prawo o ruchu drogowym`).
  final String articleRef;

  /// Krótka forma referencyjna (np. `Art. 24 ust. 7 pkt 3 PoRD`).
  final String shortRef;

  /// Zwięzłe podsumowanie normy prawnej z danego przepisu.
  final String topicSummary;

  /// Akt prawny źródłowy (`PoRD`, `Rozporządzenie ZSD`, `PoRD + Rozporządzenie ZSD`).
  final String sourceAct;

  const LegalCitation({
    required this.articleRef,
    required this.shortRef,
    required this.topicSummary,
    required this.sourceAct,
  });

  /// Domyślna polska pigułka podstawy prawnej.
  String get formattedPill => '⚖️ Podstawa prawna: $articleRef';

  /// Zlokalizowana etykieta pigułki podstawy prawnej (PL / EN / DE / UK).
  String localizedPill(String languageCode) {
    final String prefix = switch (languageCode.trim().toLowerCase()) {
      'en' => '⚖️ Legal basis',
      'de' => '⚖️ Rechtsgrundlage',
      'uk' => '⚖️ Правова підстава',
      _ => '⚖️ Podstawa prawna',
    };
    return '$prefix: $articleRef';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LegalCitation &&
          other.articleRef == articleRef &&
          other.shortRef == shortRef &&
          other.topicSummary == topicSummary &&
          other.sourceAct == sourceAct;

  @override
  int get hashCode =>
      Object.hash(articleRef, shortRef, topicSummary, sourceAct);
}

@immutable
class _KeywordCitationRule {
  final List<String> keywords;
  final LegalCitation citation;
  final int priority;

  const _KeywordCitationRule({
    required this.keywords,
    required this.citation,
    this.priority = 50,
  });
}

/// Serwis automatycznie przypisujący do każdego pytania egzaminacyjnego
/// dokładną podstawę prawną z Ustawy z dnia 20 czerwca 1997 r. – Prawo o ruchu
/// drogowym (Dz.U. 2024/2026) oraz Rozporządzenia Ministrów Infrastruktury oraz
/// SWiA w sprawie znaków i sygnałów drogowych.
class LegalArticleCitationResolver {
  static const LegalArticleCitationResolver instance =
      LegalArticleCitationResolver();

  const LegalArticleCitationResolver();

  static final RegExp _explicitSignCodeRegex = RegExp(
    r'(?<![A-Za-z0-9])([A-GTPS]|AT|BT)-(\d{1,2}[a-zA-Z]?)(?![A-Za-z0-9])',
    caseSensitive: false,
  );

  // ---------------------------------------------------------------------------
  // Kanoniczne definicje podstaw prawnych (PoRD 2026 & Rozporządzenie ZSD)
  // ---------------------------------------------------------------------------

  static const LegalCitation _cArt3And4 = LegalCitation(
    articleRef: 'Art. 3 i Art. 4 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 3 i Art. 4 PoRD',
    topicSummary:
        'Zasada ostrożności, szczególnej ostrożności i ograniczonego zaufania.',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt5 = LegalCitation(
    articleRef: 'Art. 5 ust. 1–2 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 5 PoRD',
    topicSummary:
        'Hierarchia ważności na drodze: kierujący ruchem → sygnalizacja → znaki → przepisy ogólne.',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt16 = LegalCitation(
    articleRef: 'Art. 16 ust. 1–4 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 16 PoRD',
    topicSummary:
        'Ruch prawostronny oraz obowiązek jazdy możliwie blisko prawej krawędzi jezdni.',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt17 = LegalCitation(
    articleRef: 'Art. 17 ust. 1–2 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 17 PoRD',
    topicSummary:
        'Włączanie się do ruchu i obowiązek ustąpienia pierwszeństwa innym uczestnikom.',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt18 = LegalCitation(
    articleRef: 'Art. 18 ust. 1 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 18 PoRD',
    topicSummary:
        'Ułatwianie wjazdu autobusowi (trolejbusowi) z przystanku w obszarze zabudowanym.',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt19 = LegalCitation(
    articleRef: 'Art. 19 ust. 1–3a Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 19 PoRD',
    topicSummary:
        'Prędkość bezpieczna oraz minimalny odstęp na autostradzie i drodze ekspresowej (v/2 m).',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt20 = LegalCitation(
    articleRef: 'Art. 20 ust. 1–3 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 20 PoRD',
    topicSummary:
        'Dopuszczalne limity prędkości w obszarze zabudowanym (50 km/h), strefie zamieszkania (20 km/h) i poza nimi.',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt22 = LegalCitation(
    articleRef: 'Art. 22 ust. 1–5 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 22 PoRD',
    topicSummary:
        'Zmiana kierunku jazdy lub pasa ruchu (w tym obowiązek sygnalizowania i ustąpienia pierwszeństwa).',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt22Zipper = LegalCitation(
    articleRef: 'Art. 22 ust. 4a Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 22 ust. 4a PoRD',
    topicSummary:
        'Obowiązkowa jazda na suwak przy znacznym zmniejszeniu prędkości na zwężeniu drogi.',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt23 = LegalCitation(
    articleRef: 'Art. 23 ust. 1 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 23 PoRD',
    topicSummary:
        'Zasady bezpiecznego wymijania, omijania oraz zakazy dotyczące cofania.',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt24General = LegalCitation(
    articleRef: 'Art. 24 ust. 1–6 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 24 PoRD',
    topicSummary:
        'Warunki bezpiecznego wyprzedzania, zachowanie odstępu i zakaz zwiększania prędkości przez wyprzedzanego.',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt24Prohibition = LegalCitation(
    articleRef: 'Art. 24 ust. 7 pkt 1–3 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 24 ust. 7 PoRD',
    topicSummary:
        'Zakaz wyprzedzania przy wzniesieniu, na zakręcie oznaczonym znakami oraz na skrzyżowaniu.',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt24Intersection = LegalCitation(
    articleRef: 'Art. 24 ust. 7 pkt 3 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 24 ust. 7 pkt 3 PoRD',
    topicSummary:
        'Zakaz wyprzedzania pojazdu silnikowego na skrzyżowaniu (z wyjątkiem ruchu okrężnego lub kierowanego).',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt25 = LegalCitation(
    articleRef: 'Art. 25 ust. 1–4 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 25 PoRD',
    topicSummary:
        'Przecinanie się kierunków ruchu, zasada prawej ręki oraz pierwszeństwo pojazdu szynowego.',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt26 = LegalCitation(
    articleRef: 'Art. 26 ust. 1–3 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 26 PoRD',
    topicSummary:
        'Obowiązki wobec pieszych: pierwszeństwo na przejściu i zakaz wyprzedzania przed przejściem.',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt27 = LegalCitation(
    articleRef: 'Art. 27 ust. 1–3 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 27 PoRD',
    topicSummary:
        'Pierwszeństwo rowerzysty na przejeździe dla rowerzystów oraz podczas skręcania w drogę poprzeczną.',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt28 = LegalCitation(
    articleRef: 'Art. 28 ust. 1–4 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 28 PoRD',
    topicSummary:
        'Szczególna ostrożność i zakazy przed oraz na przejeździe kolejowym i tramwajowym.',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt29And30 = LegalCitation(
    articleRef: 'Art. 29 i Art. 30 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 29 i Art. 30 PoRD',
    topicSummary:
        'Używanie sygnałów dźwiękowych oraz jazda w warunkach zmniejszonej przejrzystości powietrza.',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt31 = LegalCitation(
    articleRef: 'Art. 31 ust. 1–3 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 31 PoRD',
    topicSummary:
        'Warunki techniczne i limity prędkości podczas holowania pojazdu (30/60 km/h).',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt44 = LegalCitation(
    articleRef: 'Art. 44 ust. 1–2 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 44 PoRD',
    topicSummary:
        'Obowiązki uczestnika wypadku lub kolizji drogowej i udzielenie pierwszej pomocy.',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt46To49 = LegalCitation(
    articleRef: 'Art. 46–49 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 46–49 PoRD',
    topicSummary:
        'Zasady zatrzymania i postoju pojazdu (odległości 10 m, 15 m, 1,5 m dla pieszych).',
    sourceAct: 'PoRD',
  );

  static const LegalCitation _cArt51And52 = LegalCitation(
    articleRef: 'Art. 51–52 Ustawy – Prawo o ruchu drogowym',
    shortRef: 'Art. 51–52 PoRD',
    topicSummary:
        'Obowiązkowe używanie świateł zewnętrznych (mijania, do jazdy dziennej, drogowych, przeciwmgłowych).',
    sourceAct: 'PoRD',
  );

  // ---------------------------------------------------------------------------
  // Reguły słów kluczowych (uporządkowane wg priorytetu)
  // ---------------------------------------------------------------------------

  static const List<_KeywordCitationRule> _keywordRules = <_KeywordCitationRule>[
    _KeywordCitationRule(
      priority: 95,
      keywords: <String>[
        'na suwak',
        'jazdy na suwak',
        'zamek błyskawiczny',
        'kończy się pas',
        'zanika pas',
      ],
      citation: _cArt22Zipper,
    ),
    _KeywordCitationRule(
      priority: 94,
      keywords: <String>[
        'wyprzedzać na skrzyżowaniu',
        'wyprzedzanie na skrzyżowaniu',
        'wyprzedzania na skrzyżowaniu',
        'wyprzedzać przed skrzyżowaniem',
      ],
      citation: _cArt24Intersection,
    ),
    _KeywordCitationRule(
      priority: 92,
      keywords: <String>[
        'wierzchołku wzniesienia',
        'wierzchołka wzniesienia',
        'zakręcie oznaczonym',
        'zakazie wyprzedzania',
        'zabrania się wyprzedzania',
        'nie wolno wyprzedzać',
      ],
      citation: _cArt24Prohibition,
    ),
    _KeywordCitationRule(
      priority: 90,
      keywords: <String>[
        'kierujący ruchem',
        'kierującego ruchem',
        'policjant',
        'sygnalizacja świetlna a znaki',
        'hierarchia',
        'ważność sygnałów',
      ],
      citation: _cArt5,
    ),
    _KeywordCitationRule(
      priority: 88,
      keywords: <String>[
        'przejazd kolejowy',
        'przejeździe kolejowym',
        'przejazdu kolejowego',
        'rogatki',
        'półrogatki',
        'zapory',
        'krzyż św. andrzeja',
      ],
      citation: _cArt28,
    ),
    _KeywordCitationRule(
      priority: 87,
      keywords: <String>[
        'autobus komunikacji',
        'autobusowi',
        'trolejbus',
        'wyjeżdżającemu z przystanku',
        'z przystanku w obszarze zabudowanym',
      ],
      citation: _cArt18,
    ),
    _KeywordCitationRule(
      priority: 86,
      keywords: <String>[
        'przejście dla pieszych',
        'przejściu dla pieszych',
        'przejścia dla pieszych',
        'pieszy wchodzący',
        'pieszego wchodzącego',
        'ustąpić pieszemu',
      ],
      citation: _cArt26,
    ),
    _KeywordCitationRule(
      priority: 85,
      keywords: <String>[
        'przejazd dla rowerzystów',
        'przejeździe dla rowerzystów',
        'przejazdu dla rowerzystów',
        'rowerzysta',
        'rowerzyście',
        'ścieżka rowerowa',
        'droga dla rowerów',
      ],
      citation: _cArt27,
    ),
    _KeywordCitationRule(
      priority: 84,
      keywords: <String>[
        'holowanie',
        'holowania',
        'holowanego',
        'holującego',
        'linka holownicza',
        'połączenie sztywne',
      ],
      citation: _cArt31,
    ),
    _KeywordCitationRule(
      priority: 83,
      keywords: <String>[
        'wypadek drogowy',
        'wypadku drogowego',
        'uczestnik wypadku',
        'pierwsza pomoc',
        'pierwszej pomocy',
        'rko',
        'poszkodowanemu',
      ],
      citation: _cArt44,
    ),
    _KeywordCitationRule(
      priority: 82,
      keywords: <String>[
        'zatrzymanie',
        'zatrzymania',
        'postój',
        'postoju',
        'parkowanie',
        'parkowania',
        '10 m',
        '15 m',
        '1,5 m',
        'chodniku',
      ],
      citation: _cArt46To49,
    ),
    _KeywordCitationRule(
      priority: 80,
      keywords: <String>[
        'mgła',
        'mgle',
        'zmniejszonej przejrzystości',
        'sygnał dźwiękowy',
        'sygnału dźwiękowego',
        'klakson',
        'przeciwmgłowe tylne',
      ],
      citation: _cArt29And30,
    ),
    _KeywordCitationRule(
      priority: 79,
      keywords: <String>[
        'światła mijania',
        'świateł mijania',
        'światła do jazdy dziennej',
        'światła drogowe',
        'świateł drogowych',
        'światła pozycyjne',
        'światła awaryjne',
        'od zmierzchu do świtu',
      ],
      citation: _cArt51And52,
    ),
    _KeywordCitationRule(
      priority: 78,
      keywords: <String>[
        'połowa prędkości',
        'bezpieczny odstęp',
        'odstęp na autostradzie',
        'odstęp na drodze ekspresowej',
        'prędkość bezpieczna',
        'prędkości bezpiecznej',
      ],
      citation: _cArt19,
    ),
    _KeywordCitationRule(
      priority: 76,
      keywords: <String>[
        'dopuszczalna prędkość',
        'dopuszczalnej prędkości',
        'limit prędkości',
        'obszarze zabudowanym',
        'strefie zamieszkania',
        'autostradzie',
        'drodze ekspresowej',
        'km/h',
      ],
      citation: _cArt20,
    ),
    _KeywordCitationRule(
      priority: 74,
      keywords: <String>[
        'włączanie się do ruchu',
        'włączając się do ruchu',
        'wyjeżdżając z posesji',
        'drogi gruntowej',
        'drogi wewnętrznej',
        'strefy ruchu',
      ],
      citation: _cArt17,
    ),
    _KeywordCitationRule(
      priority: 72,
      keywords: <String>[
        'wyprzedzanie',
        'wyprzedzania',
        'wyprzedzać',
        'wyprzedzając',
      ],
      citation: _cArt24General,
    ),
    _KeywordCitationRule(
      priority: 70,
      keywords: <String>[
        'wymijanie',
        'wymijania',
        'omijanie',
        'omijania',
        'cofanie',
        'cofania',
        'cofając',
      ],
      citation: _cArt23,
    ),
    _KeywordCitationRule(
      priority: 68,
      keywords: <String>[
        'zmiana pasa',
        'zmiany pasa',
        'zmieniając pas',
        'zmiana kierunku',
        'zmiany kierunku',
        'zawracanie',
        'zawracania',
        'kierunkowskaz',
      ],
      citation: _cArt22,
    ),
    _KeywordCitationRule(
      priority: 66,
      keywords: <String>[
        'skrzyżowaniu równorzędnym',
        'zasada prawej ręki',
        'z prawej strony',
        'tramwaj',
        'pojazd szynowy',
        'przecinają się kierunki',
        'pierwszeństwo przejazdu',
      ],
      citation: _cArt25,
    ),
    _KeywordCitationRule(
      priority: 64,
      keywords: <String>[
        'ruch prawostronny',
        'prawej krawędzi jezdni',
        'prawego pasa',
      ],
      citation: _cArt16,
    ),
    _KeywordCitationRule(
      priority: 60,
      keywords: <String>[
        'szczególną ostrożność',
        'szczególnej ostrożności',
        'ograniczonego zaufania',
      ],
      citation: _cArt3And4,
    ),
  ];

  /// Rozwiązuje dokładną podstawę prawną dla pytania egzaminacyjnego WORD.
  LegalCitation resolveForQuestion(
    QuestionModel question, {
    List<String> detectedSignCodes = const <String>[],
  }) {
    return resolve(
      questionTextPl: question.questionText['pl'] ?? '',
      explanationPl: question.explanationPl,
      thematicCategory: question.thematicCategory,
      detectedSignCodes: detectedSignCodes,
    );
  }

  /// Rozwiązuje podstawę prawną na podstawie treści pytania, wyjaśnienia,
  /// działu tematycznego oraz kodów znaków drogowych.
  LegalCitation resolve({
    required String questionTextPl,
    String explanationPl = '',
    String thematicCategory = '',
    List<String> detectedSignCodes = const <String>[],
  }) {
    final String combinedLower =
        '${questionTextPl.trim()} ${explanationPl.trim()}'.toLowerCase();

    final List<String> signCodes = detectedSignCodes.isNotEmpty
        ? detectedSignCodes
        : _extractSignCodes('$questionTextPl $explanationPl');

    // 1. Sprawdź reguły słów kluczowych o najwyższym priorytecie
    // (szczególne zakazy/manewry PoRD mają pierwszeństwo przed ogólnym opisem).
    _KeywordCitationRule? bestRule;
    for (final rule in _keywordRules) {
      for (final kw in rule.keywords) {
        if (combinedLower.contains(kw)) {
          if (bestRule == null || rule.priority > bestRule.priority) {
            bestRule = rule;
          }
          break;
        }
      }
    }

    // Jeśli wykryto znaki drogowe i pytanie należy do kategorii znaków/sygnałów
    // lub nie ma jeszcze silnej reguły > 85, dopasuj konkretny przepis Rozporządzenia ZSD.
    if (signCodes.isNotEmpty) {
      final LegalCitation? signCitation = _resolveBySignCodes(signCodes);
      if (signCitation != null) {
        if (bestRule == null || bestRule.priority < 85) {
          return signCitation;
        }
      }
    }

    if (bestRule != null) {
      return bestRule.citation;
    }

    // 2. Dopasowanie po dziale tematycznym (22 działy WORD)
    final LegalCitation? byCategory = _resolveByThematicCategory(
      thematicCategory,
    );
    if (byCategory != null) {
      return byCategory;
    }

    // 3. Bezpieczny fallback prawny (zasada ostrożności PoRD)
    return _cArt3And4;
  }

  List<String> _extractSignCodes(String text) {
    final List<String> codes = <String>[];
    for (final match in _explicitSignCodeRegex.allMatches(text)) {
      final String? prefix = match.group(1);
      final String? suffix = match.group(2);
      if (prefix != null && suffix != null) {
        codes.add('${prefix.toUpperCase()}-${suffix.toLowerCase()}');
      }
    }
    return codes;
  }

  LegalCitation? _resolveBySignCodes(List<String> codes) {
    if (codes.isEmpty) return null;
    final String primary = codes.first.toUpperCase();

    // Konkretne kluczowe znaki w bazie WORD
    if (primary == 'B-20') {
      return const LegalCitation(
        articleRef:
            '§ 21 ust. 1 pkt 1 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        shortRef: '§ 21 ust. 1 pkt 1 ZSD (STOP)',
        topicSummary:
            'Obowiązek zatrzymania pojazdu przed wjazdem na skrzyżowanie i ustąpienia pierwszeństwa.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (primary == 'A-7') {
      return const LegalCitation(
        articleRef:
            '§ 5 ust. 5 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        shortRef: '§ 5 ust. 5 ZSD (A-7)',
        topicSummary:
            'Ostrzeżenie o skrzyżowaniu z drogą z pierwszeństwem i nakaz ustąpienia pierwszeństwa.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (primary == 'D-1' || primary == 'D-2') {
      return const LegalCitation(
        articleRef:
            '§ 43 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        shortRef: '§ 43 ZSD (D-1/D-2)',
        topicSummary:
            'Początek oraz koniec drogi z pierwszeństwem przejazdu.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (primary == 'B-25' || primary == 'B-26') {
      return const LegalCitation(
        articleRef:
            '§ 23 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        shortRef: '§ 23 ZSD (B-25/B-26)',
        topicSummary:
            'Zakaz wyprzedzania pojazdów silnikowych wielośladowych lub przez samochody ciężarowe.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (primary == 'B-33') {
      return const LegalCitation(
        articleRef:
            '§ 27 ust. 1 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        shortRef: '§ 27 ust. 1 ZSD (B-33)',
        topicSummary: 'Ograniczenie dopuszczalnej prędkości wyrażone w km/h.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (primary == 'B-35' || primary == 'B-36') {
      return const LegalCitation(
        articleRef:
            '§ 28 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        shortRef: '§ 28 ZSD (B-35/B-36)',
        topicSummary: 'Zakaz postoju (B-35) oraz zakaz zatrzymywania się (B-36).',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (primary == 'C-12') {
      return const LegalCitation(
        articleRef:
            '§ 36 ust. 1 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        shortRef: '§ 36 ust. 1 ZSD (C-12)',
        topicSummary:
            'Nakaz jazdy wokół wyspy w kierunku wskazanym na znaku (ruch okrężny).',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (primary == 'D-40' || primary == 'D-41') {
      return const LegalCitation(
        articleRef:
            '§ 58 Rozporządzenia w sprawie znaków i sygnałów drogowych oraz Art. 20 ust. 2 PoRD',
        shortRef: '§ 58 ZSD / Art. 20 ust. 2 PoRD',
        topicSummary:
            'Strefa zamieszkania: max 20 km/h, pierwszeństwo pieszych, postój tylko w wyznaczonych miejscach.',
        sourceAct: 'PoRD + Rozporządzenie ZSD',
      );
    }
    if (primary == 'P-4') {
      return const LegalCitation(
        articleRef:
            '§ 86 ust. 5 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        shortRef: '§ 86 ust. 5 ZSD (P-4)',
        topicSummary:
            'Linia podwójna ciągła — całkowity zakaz przejeżdżania i najeżdżania na linię.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (primary == 'S-2') {
      return const LegalCitation(
        articleRef:
            '§ 96 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        shortRef: '§ 96 ZSD (S-2)',
        topicSummary:
            'Warunkowe zezwolenie na skręt po uprzednim zatrzymaniu i ustąpieniu pierwszeństwa.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }

    // Grupy znaków wg Rozporządzenia ZSD
    if (primary.startsWith('A-')) {
      return LegalCitation(
        articleRef:
            '§ 3–14 Rozporządzenia w sprawie znaków i sygnałów drogowych ($primary)',
        shortRef: '§ 3–14 ZSD ($primary)',
        topicSummary:
            'Znaki ostrzegawcze uprzedzające o miejscach niebezpiecznych na drodze.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (primary.startsWith('B-')) {
      return LegalCitation(
        articleRef:
            '§ 15–34 Rozporządzenia w sprawie znaków i sygnałów drogowych ($primary)',
        shortRef: '§ 15–34 ZSD ($primary)',
        topicSummary:
            'Znaki zakazu obowiązujące od miejsca ustawienia do najbliższego skrzyżowania lub znaku odwołującego.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (primary.startsWith('C-')) {
      return LegalCitation(
        articleRef:
            '§ 35–42 Rozporządzenia w sprawie znaków i sygnałów drogowych ($primary)',
        shortRef: '§ 35–42 ZSD ($primary)',
        topicSummary:
            'Znaki nakazu określające obowiązujący kierunek jazdy lub sposób korzystania z drogi.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (primary.startsWith('D-') ||
        primary.startsWith('E-') ||
        primary.startsWith('F-') ||
        primary.startsWith('G-') ||
        primary.startsWith('T-')) {
      return LegalCitation(
        articleRef:
            '§ 43–84 Rozporządzenia w sprawie znaków i sygnałów drogowych ($primary)',
        shortRef: '§ 43–84 ZSD ($primary)',
        topicSummary:
            'Znaki informacyjne, kierunku, uzupełniające oraz tabliczki precyzujące organizację ruchu.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (primary.startsWith('P-')) {
      return LegalCitation(
        articleRef:
            '§ 85–94 Rozporządzenia w sprawie znaków i sygnałów drogowych ($primary)',
        shortRef: '§ 85–94 ZSD ($primary)',
        topicSummary:
            'Znaki drogowe poziome regulujące tor jazdy, wyprzedzanie i zatrzymanie.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (primary.startsWith('S-') ||
        primary.startsWith('AT-') ||
        primary.startsWith('BT-')) {
      return LegalCitation(
        articleRef:
            '§ 95–108 Rozporządzenia w sprawie znaków i sygnałów drogowych ($primary)',
        shortRef: '§ 95–108 ZSD ($primary)',
        topicSummary:
            'Sygnały świetlne nadawane przez sygnalizatory dla kierujących pojazdami.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }

    return null;
  }

  LegalCitation? _resolveByThematicCategory(String category) {
    final String lower = category.trim().toLowerCase();
    if (lower.isEmpty) return null;

    if (lower.contains('znaki ostrzegawcze')) {
      return const LegalCitation(
        articleRef:
            '§ 3–14 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        shortRef: '§ 3–14 ZSD',
        topicSummary: 'Znaki ostrzegawcze oraz obowiązek szczególnej ostrożności.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (lower.contains('znaki zakazu')) {
      return const LegalCitation(
        articleRef:
            '§ 15–34 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        shortRef: '§ 15–34 ZSD',
        topicSummary: 'Znaki zakazu obowiązujące uczestników ruchu drogowego.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (lower.contains('znaki nakazu')) {
      return const LegalCitation(
        articleRef:
            '§ 35–42 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        shortRef: '§ 35–42 ZSD',
        topicSummary: 'Znaki nakazu wyznaczające wymagany sposób jazdy.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (lower.contains('znaki informacyjne')) {
      return const LegalCitation(
        articleRef:
            '§ 43–60 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        shortRef: '§ 43–60 ZSD',
        topicSummary: 'Znaki informacyjne o rodzaju drogi i zasadach ruchu.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (lower.contains('znaki poziome')) {
      return const LegalCitation(
        articleRef:
            '§ 85–94 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        shortRef: '§ 85–94 ZSD',
        topicSummary: 'Znaki poziome umieszczone na nawierzchni jezdni.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (lower.contains('sygnalizacja świetlna')) {
      return const LegalCitation(
        articleRef:
            '§ 95–108 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        shortRef: '§ 95–108 ZSD',
        topicSummary: 'Sygnały świetlne na skrzyżowaniach i przejazdach.',
        sourceAct: 'Rozporządzenie ZSD',
      );
    }
    if (lower.contains('osoby uprawnione') || lower.contains('sygnały dawane')) {
      return _cArt5;
    }
    if (lower.contains('pierwszeństwo')) {
      return _cArt25;
    }
    if (lower.contains('prędkość') || lower.contains('hamowanie')) {
      return _cArt20;
    }
    if (lower.contains('manewry') || lower.contains('wyprzedzanie')) {
      return _cArt24General;
    }
    if (lower.contains('zatrzymanie') || lower.contains('postój')) {
      return _cArt46To49;
    }
    if (lower.contains('pieszych') || lower.contains('rowerzystów')) {
      return _cArt26;
    }
    if (lower.contains('włączanie się do ruchu')) {
      return _cArt17;
    }
    if (lower.contains('świateł') || lower.contains('sygnałów dźwiękowych')) {
      return _cArt51And52;
    }
    if (lower.contains('autostrady') || lower.contains('drogach specjalnych')) {
      return _cArt19;
    }
    if (lower.contains('pierwsza pomoc') || lower.contains('wypadek')) {
      return _cArt44;
    }
    if (lower.contains('przejazd') || lower.contains('kolej')) {
      return _cArt28;
    }

    return null;
  }
}
