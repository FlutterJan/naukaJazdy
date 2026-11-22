import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';

/// Wpis słownika kodeksowego tłumaczącego polskie frazy prawne i drogowe
/// na języki EN, DE oraz UK.
@immutable
class _LegalPhraseEntry {
  final String plPattern;
  final String en;
  final String de;
  final String uk;
  final String? plLabel;
  final bool wholeWord;

  const _LegalPhraseEntry({
    required this.plPattern,
    required this.en,
    required this.de,
    required this.uk,
    this.plLabel,
    this.wholeWord = false,
  });

  String translationFor(AppLanguage language) => switch (language) {
        AppLanguage.en => en,
        AppLanguage.de => de,
        AppLanguage.uk => uk,
        AppLanguage.pl => plLabel ?? plPattern,
      };
}

/// Reguła dopasowująca podstawę prawną PoRD 2026 / Dz.U. 2019 poz. 2310.
@immutable
class _LegalBasisRule {
  final List<String> keywords;
  final String pl;
  final String en;
  final String de;
  final String uk;

  const _LegalBasisRule({
    required this.keywords,
    required this.pl,
    required this.en,
    required this.de,
    required this.uk,
  });

  String textFor(AppLanguage language) => switch (language) {
        AppLanguage.pl => pl,
        AppLanguage.en => en,
        AppLanguage.de => de,
        AppLanguage.uk => uk,
      };
}

/// Wielojęzyczny silnik wyjaśnień kodeksowych (`PL / EN / DE / UA`) działający
/// w 100% offline.
///
/// Rozwiązuje problem wyłącznie polskiej kolumny `Podpowiedz` w bazach CSV:
/// - dla `AppLanguage.pl`: zwraca zweryfikowane polskie wyjaśnienie wraz
///   z podstawą prawną,
/// - dla `AppLanguage.en`, `AppLanguage.de`, `AppLanguage.uk`: tłumaczy
///   strukturę odpowiedzi (*„Tak. …” / „Nie. …”*), kody znaków drogowych
///   (`A-1..T-34`, `P-*`, `S-*`, `G-*`) z `road_signs_pl.json`, kluczowe
///   zwroty kodeksowe i limity prędkości, opcjonalnie zachowując polskie
///   oznaczenie w nawiasie.
class MultilingualQuestionExplanationService {
  static final MultilingualQuestionExplanationService instance =
      MultilingualQuestionExplanationService._internal(
    RoadSignRepository.instance,
  );

  final RoadSignRepository _signRepository;

  MultilingualQuestionExplanationService._internal(this._signRepository);

  /// Konstruktor dla testów jednostkowych z wyizolowanym repozytorium znaków.
  @visibleForTesting
  MultilingualQuestionExplanationService.withRepository(this._signRepository);

  static final RegExp _signCodeWithPrefixRegex = RegExp(
    r'(?:znak(?:u|iem|i)?\s+)?(?<![A-Za-z0-9])(AT|BT|[A-GTPS])-(\d{1,2}[a-zA-Z]?(?:/\d{1,2}[a-zA-Z]?)?)(?![A-Za-z0-9])',
    caseSensitive: false,
  );

  static final RegExp _signCodeRegex = RegExp(
    r'(?<![A-Za-z0-9])(AT|BT|[A-GTPS])-(\d{1,2}[a-zA-Z]?(?:/\d{1,2}[a-zA-Z]?)?)(?![A-Za-z0-9])',
    caseSensitive: false,
  );

  static final RegExp _hasExplicitLegalRefRegex = RegExp(
    r'\b(art\.|§|dz\.?\s*u\.|pord|prawo o ruchu drogowym|rozporz[aą]dzeni)\b',
    caseSensitive: false,
  );

  static final RegExp _leadingYesRegex = RegExp(
    r'^\s*tak([.,:!;\s]+)',
    caseSensitive: false,
  );

  static final RegExp _leadingNoRegex = RegExp(
    r'^\s*nie([.,:!;\s]+)',
    caseSensitive: false,
  );

  static const List<_LegalBasisRule> _legalBasisRules = <_LegalBasisRule>[
    _LegalBasisRule(
      keywords: <String>[
        'prędkoś',
        'km/h',
        'obszarze zabudowanym',
        'obszar zabudowany',
        'strefie zamieszkania',
        'autostrad',
        'ekspresow',
      ],
      pl: 'art. 20 i art. 21 ustawy Prawo o ruchu drogowym (PoRD 2026)',
      en: 'Art. 20 & Art. 21 Polish Road Traffic Act (PoRD 2026)',
      de: 'Art. 20 & Art. 21 Polnisches Straßenverkehrsgesetz (PoRD 2026)',
      uk: 'ст. 20 та ст. 21 Закону Польщі про дорожній рух (PoRD 2026)',
    ),
    _LegalBasisRule(
      keywords: <String>[
        'pierwszeństw',
        'ustąp',
        'skrzyżowan',
        'prawej strony',
        'tramwaj',
        'rondo',
        'okrężnym',
      ],
      pl: 'art. 25 i art. 26 ustawy Prawo o ruchu drogowym (PoRD 2026)',
      en: 'Art. 25 & Art. 26 Polish Road Traffic Act (PoRD 2026)',
      de: 'Art. 25 & Art. 26 Polnisches Straßenverkehrsgesetz (PoRD 2026)',
      uk: 'ст. 25 та ст. 26 Закону Польщі про дорожній рух (PoRD 2026)',
    ),
    _LegalBasisRule(
      keywords: <String>[
        'wyprzedza',
        'omija',
        'wymija',
        'linia podwójna ciągła',
        'p-4',
      ],
      pl: 'art. 24 ustawy Prawo o ruchu drogowym (PoRD 2026)',
      en: 'Art. 24 Polish Road Traffic Act (PoRD 2026)',
      de: 'Art. 24 Polnisches Straßenverkehrsgesetz (PoRD 2026)',
      uk: 'ст. 24 Закону Польщі про дорожній рух (PoRD 2026)',
    ),
    _LegalBasisRule(
      keywords: <String>[
        'pieszy',
        'pieszego',
        'pieszym',
        'przejściu dla pieszych',
        'przejście dla pieszych',
      ],
      pl: 'art. 13, art. 14 i art. 26 ustawy Prawo o ruchu drogowym (PoRD 2026)',
      en: 'Art. 13, 14 & 26 Polish Road Traffic Act (PoRD 2026)',
      de: 'Art. 13, 14 & 26 Polnisches Straßenverkehrsgesetz (PoRD 2026)',
      uk: 'ст. 13, 14 та 26 Закону Польщі про дорожній рух (PoRD 2026)',
    ),
    _LegalBasisRule(
      keywords: <String>[
        'przejazd kolejow',
        'rogatk',
        'zapory',
        'krzyż św. andrzeja',
      ],
      pl: 'art. 28 ustawy Prawo o ruchu drogowym (PoRD 2026)',
      en: 'Art. 28 Polish Road Traffic Act (PoRD 2026)',
      de: 'Art. 28 Polnisches Straßenverkehrsgesetz (PoRD 2026)',
      uk: 'ст. 28 Закону Польщі про дорожній рух (PoRD 2026)',
    ),
    _LegalBasisRule(
      keywords: <String>[
        'zatrzymywani',
        'postój',
        'postoju',
        'parkowan',
        'chodnik',
      ],
      pl: 'art. 46–49 ustawy Prawo o ruchu drogowym (PoRD 2026)',
      en: 'Art. 46–49 Polish Road Traffic Act (PoRD 2026)',
      de: 'Art. 46–49 Polnisches Straßenverkehrsgesetz (PoRD 2026)',
      uk: 'ст. 46–49 Закону Польщі про дорожній рух (PoRD 2026)',
    ),
    _LegalBasisRule(
      keywords: <String>[
        'światła',
        'świateł',
        'mijania',
        'drogowe',
        'przeciwmgłow',
        'dziennej',
      ],
      pl: 'art. 51 i art. 52 ustawy Prawo o ruchu drogowym (PoRD 2026)',
      en: 'Art. 51 & Art. 52 Polish Road Traffic Act (PoRD 2026)',
      de: 'Art. 51 & Art. 52 Polnisches Straßenverkehrsgesetz (PoRD 2026)',
      uk: 'ст. 51 та ст. 52 Закону Польщі про дорожній рух (PoRD 2026)',
    ),
    _LegalBasisRule(
      keywords: <String>[
        'alkohol',
        'promil',
        'nietrzeźw',
        'po użyciu',
      ],
      pl: 'art. 45 PoRD oraz art. 87 k.w. / art. 178a k.k.',
      en: 'Art. 45 Road Traffic Act & Art. 87 Misdemeanours Code / Art. 178a Penal Code',
      de: 'Art. 45 StVG (PoRD) sowie Art. 87 OWiG / Art. 178a StGB',
      uk: 'ст. 45 PoRD та ст. 87 Кодексу про проступки / ст. 178a КК',
    ),
    _LegalBasisRule(
      keywords: <String>[
        'pierwsza pomoc',
        'resuscytac',
        'rko',
        'wypadk',
        'poszkodowan',
      ],
      pl: 'art. 44 ustawy Prawo o ruchu drogowym oraz art. 162 k.k.',
      en: 'Art. 44 Polish Road Traffic Act & Art. 162 Penal Code',
      de: 'Art. 44 Polnisches Straßenverkehrsgesetz & Art. 162 StGB',
      uk: 'ст. 44 Закону про дорожній рух та ст. 162 Кримінального кодексу',
    ),
    _LegalBasisRule(
      keywords: <String>[
        'pasy bezpieczeństwa',
        'fotelik',
        'telefon',
        'trójkąt',
        'gaśnic',
      ],
      pl: 'art. 39 i art. 45 ustawy Prawo o ruchu drogowym (PoRD 2026)',
      en: 'Art. 39 & Art. 45 Polish Road Traffic Act (PoRD 2026)',
      de: 'Art. 39 & Art. 45 Polnisches Straßenverkehrsgesetz (PoRD 2026)',
      uk: 'ст. 39 та ст. 45 Закону Польщі про дорожній рух (PoRD 2026)',
    ),
  ];

  /// Słownik zwrotów kodeksowych posortowany od najdłuższych fraz do najkrótszych.
  static const List<_LegalPhraseEntry> _legalPhrases = <_LegalPhraseEntry>[
    _LegalPhraseEntry(
      plPattern: 'skrzyżowanie o ruchu okrężnym',
      plLabel: 'skrzyżowanie o ruchu okrężnym',
      en: 'roundabout',
      de: 'Kreisverkehr',
      uk: 'перехрестя з круговим рухом',
    ),
    _LegalPhraseEntry(
      plPattern: 'prędkość dopuszczalna wynosi',
      en: 'the speed limit is',
      de: 'beträgt die zulässige Höchstgeschwindigkeit',
      uk: 'дозволена швидкість становить',
    ),
    _LegalPhraseEntry(
      plPattern: 'dopuszczalna prędkość wynosi',
      en: 'the maximum permitted speed is',
      de: 'beträgt die zulässige Höchstgeschwindigkeit',
      uk: 'максимально дозволена швидкість становить',
    ),
    _LegalPhraseEntry(
      plPattern: 'bezwzględne pierwszeństwo',
      plLabel: 'bezwzględne pierwszeństwo',
      en: 'absolute right of way',
      de: 'unbedingte Vorfahrt',
      uk: 'безумовна перевага в русі',
    ),
    _LegalPhraseEntry(
      plPattern: 'kierujący pojazdem ma obowiązek',
      en: 'the driver is obliged to',
      de: 'der Fahrzeugführer ist verpflichtet',
      uk: 'водій транспортного засобу зобов’язаний',
    ),
    _LegalPhraseEntry(
      plPattern: 'kierujący ma obowiązek',
      en: 'the driver must',
      de: 'der Fahrer muss',
      uk: 'водій зобов’язаний',
    ),
    _LegalPhraseEntry(
      plPattern: 'ustąpić pierwszeństwa',
      plLabel: 'ustąpić pierwszeństwa',
      en: 'give way',
      de: 'Vorfahrt gewähren',
      uk: 'дати дорогу',
    ),
    _LegalPhraseEntry(
      plPattern: 'ustąpienia pierwszeństwa',
      plLabel: 'ustąpienie pierwszeństwa',
      en: 'giving way',
      de: 'Gewähren der Vorfahrt',
      uk: 'надання переваги в русі',
    ),
    _LegalPhraseEntry(
      plPattern: 'ustąp pierwszeństwa',
      plLabel: 'ustąp pierwszeństwa',
      en: 'give way',
      de: 'Vorfahrt gewähren',
      uk: 'дати дорогу',
    ),
    _LegalPhraseEntry(
      plPattern: 'pierwszeństwo przejazdu',
      plLabel: 'pierwszeństwo przejazdu',
      en: 'right of way',
      de: 'Vorfahrt',
      uk: 'перевага в русі',
    ),
    _LegalPhraseEntry(
      plPattern: 'linia podwójna ciągła',
      plLabel: 'linia podwójna ciągła',
      en: 'double solid line',
      de: 'doppelte durchgezogene Linie',
      uk: 'подвійна суцільна лінія',
    ),
    _LegalPhraseEntry(
      plPattern: 'linii podwójnej ciągłej',
      plLabel: 'linia podwójna ciągła',
      en: 'double solid line',
      de: 'doppelte durchgezogene Linie',
      uk: 'подвійної суцільної лінії',
    ),
    _LegalPhraseEntry(
      plPattern: 'przejście dla pieszych',
      plLabel: 'przejście dla pieszych',
      en: 'pedestrian crossing',
      de: 'Fußgängerüberweg',
      uk: 'пішохідний перехід',
    ),
    _LegalPhraseEntry(
      plPattern: 'przejściem dla pieszych',
      plLabel: 'przejście dla pieszych',
      en: 'pedestrian crossing',
      de: 'Fußgängerüberweg',
      uk: 'пішохідним переходом',
    ),
    _LegalPhraseEntry(
      plPattern: 'przejściu dla pieszych',
      plLabel: 'przejście dla pieszych',
      en: 'pedestrian crossing',
      de: 'Fußgängerüberweg',
      uk: 'пішохідному переході',
    ),
    _LegalPhraseEntry(
      plPattern: 'przejazd dla rowerzystów',
      plLabel: 'przejazd dla rowerzystów',
      en: 'cycle crossing',
      de: 'Radfahrerüberfahrt',
      uk: 'велосипедний переїзд',
    ),
    _LegalPhraseEntry(
      plPattern: 'przejazd kolejowy',
      plLabel: 'przejazd kolejowy',
      en: 'railway level crossing',
      de: 'Bahnübergang',
      uk: 'залізничний переїзд',
    ),
    _LegalPhraseEntry(
      plPattern: 'przejeździe kolejowym',
      plLabel: 'przejazd kolejowy',
      en: 'railway level crossing',
      de: 'Bahnübergang',
      uk: 'залізничному переїзді',
    ),
    _LegalPhraseEntry(
      plPattern: 'strefa zamieszkania',
      plLabel: 'strefa zamieszkania',
      en: 'residential zone',
      de: 'verkehrsberuhigter Bereich',
      uk: 'житлова зона',
    ),
    _LegalPhraseEntry(
      plPattern: 'strefie zamieszkania',
      plLabel: 'strefa zamieszkania',
      en: 'residential zone',
      de: 'verkehrsberuhigter Bereich',
      uk: 'житловій зоні',
    ),
    _LegalPhraseEntry(
      plPattern: 'strefy zamieszkania',
      plLabel: 'strefa zamieszkania',
      en: 'residential zone',
      de: 'verkehrsberuhigter Bereich',
      uk: 'житлової зони',
    ),
    _LegalPhraseEntry(
      plPattern: 'obszar zabudowany',
      plLabel: 'obszar zabudowany',
      en: 'built-up area',
      de: 'geschlossene Ortschaft',
      uk: 'населений пункт',
    ),
    _LegalPhraseEntry(
      plPattern: 'obszarze zabudowanym',
      plLabel: 'obszar zabudowany',
      en: 'built-up area',
      de: 'geschlossener Ortschaft',
      uk: 'населеному пункті',
    ),
    _LegalPhraseEntry(
      plPattern: 'obszarem zabudowanym',
      plLabel: 'poza obszarem zabudowanym',
      en: 'outside built-up area',
      de: 'außerhalb geschlossener Ortschaften',
      uk: 'поза населеним пунктом',
    ),
    _LegalPhraseEntry(
      plPattern: 'droga ekspresowa',
      plLabel: 'droga ekspresowa',
      en: 'expressway',
      de: 'Schnellstraße',
      uk: 'швидкісна дорога',
    ),
    _LegalPhraseEntry(
      plPattern: 'drodze ekspresowej',
      plLabel: 'droga ekspresowa',
      en: 'expressway',
      de: 'Schnellstraße',
      uk: 'швидкісній дорозі',
    ),
    _LegalPhraseEntry(
      plPattern: 'droga dwujezdniowa',
      plLabel: 'droga dwujezdniowa',
      en: 'dual carriageway',
      de: 'zweibahnige Straße',
      uk: 'дорога з двома проїзними частинами',
    ),
    _LegalPhraseEntry(
      plPattern: 'droga jednojezdniowa',
      plLabel: 'droga jednojezdniowa',
      en: 'single carriageway',
      de: 'einbahnige Straße',
      uk: 'дорога з однією проїзною частиною',
    ),
    _LegalPhraseEntry(
      plPattern: 'droga z pierwszeństwem',
      plLabel: 'droga z pierwszeństwem',
      en: 'priority road',
      de: 'Vorfahrtstraße',
      uk: 'головна дорога',
    ),
    _LegalPhraseEntry(
      plPattern: 'drodze z pierwszeństwem',
      plLabel: 'droga z pierwszeństwem',
      en: 'priority road',
      de: 'Vorfahrtstraße',
      uk: 'головній дорозі',
    ),
    _LegalPhraseEntry(
      plPattern: 'skrzyżowanie równorzędne',
      plLabel: 'skrzyżowanie równorzędne',
      en: 'unmarked intersection',
      de: 'gleichrangige Kreuzung',
      uk: 'рівнозначне перехрестя',
    ),
    _LegalPhraseEntry(
      plPattern: 'skrzyżowaniu równorzędnym',
      plLabel: 'skrzyżowanie równorzędne',
      en: 'unmarked intersection',
      de: 'gleichrangiger Kreuzung',
      uk: 'рівнозначному перехресті',
    ),
    _LegalPhraseEntry(
      plPattern: 'reguła prawej ręki',
      plLabel: 'reguła prawej ręki',
      en: 'right-hand rule',
      de: 'Rechts-vor-links-Regel',
      uk: 'правило правої руки',
    ),
    _LegalPhraseEntry(
      plPattern: 'zakaz zatrzymywania się',
      plLabel: 'zakaz zatrzymywania się',
      en: 'no stopping',
      de: 'absolutes Halteverbot',
      uk: 'заборона зупинки',
    ),
    _LegalPhraseEntry(
      plPattern: 'zakaz postoju',
      plLabel: 'zakaz postoju',
      en: 'no parking',
      de: 'eingeschränktes Halteverbot',
      uk: 'заборона стоянки',
    ),
    _LegalPhraseEntry(
      plPattern: 'światła do jazdy dziennej',
      plLabel: 'światła do jazdy dziennej',
      en: 'daytime running lights',
      de: 'Tagfahrlicht',
      uk: 'денні ходові вогні',
    ),
    _LegalPhraseEntry(
      plPattern: 'światła mijania',
      plLabel: 'światła mijania',
      en: 'dipped headlights',
      de: 'Abblendlicht',
      uk: 'ближнє світло фар',
    ),
    _LegalPhraseEntry(
      plPattern: 'świateł mijania',
      plLabel: 'światła mijania',
      en: 'dipped headlights',
      de: 'Abblendlicht',
      uk: 'ближнього світла фар',
    ),
    _LegalPhraseEntry(
      plPattern: 'światła drogowe',
      plLabel: 'światła drogowe',
      en: 'main-beam headlights',
      de: 'Fernlicht',
      uk: 'дальнє світло фар',
    ),
    _LegalPhraseEntry(
      plPattern: 'światła przeciwmgłowe',
      plLabel: 'światła przeciwmgłowe',
      en: 'fog lights',
      de: 'Nebelscheinwerfer',
      uk: 'протитуманні фари',
    ),
    _LegalPhraseEntry(
      plPattern: 'trójkąt ostrzegawczy',
      plLabel: 'trójkąt ostrzegawczy',
      en: 'warning triangle',
      de: 'Warndreieck',
      uk: 'знак аварійної зупинки',
    ),
    _LegalPhraseEntry(
      plPattern: 'pasy bezpieczeństwa',
      plLabel: 'pasy bezpieczeństwa',
      en: 'seat belts',
      de: 'Sicherheitsgurte',
      uk: 'ремені безпеки',
    ),
    _LegalPhraseEntry(
      plPattern: 'pojazd uprzywilejowany',
      plLabel: 'pojazd uprzywilejowany',
      en: 'emergency vehicle',
      de: 'Einsatzfahrzeug',
      uk: 'транспортний засіб із спецсигналами',
    ),
    _LegalPhraseEntry(
      plPattern: 'kierunek jazdy',
      en: 'direction of travel',
      de: 'Fahrtrichtung',
      uk: 'напрямок руху',
    ),
    _LegalPhraseEntry(
      plPattern: 'zmiana pasa ruchu',
      en: 'lane change',
      de: 'Fahrstreifenwechsel',
      uk: 'перестроювання',
    ),
    _LegalPhraseEntry(
      plPattern: 'pas ruchu',
      plLabel: 'pas ruchu',
      en: 'traffic lane',
      de: 'Fahrstreifen',
      uk: 'смуга руху',
    ),
    _LegalPhraseEntry(
      plPattern: 'zachować bezpieczny odstęp',
      en: 'keep a safe distance',
      de: 'ausreichenden Sicherheitsabstand einhalten',
      uk: 'дотримуватися безпечної дистанції',
    ),
    _LegalPhraseEntry(
      plPattern: 'zachować szczególną ostrożność',
      en: 'exercise extreme caution',
      de: 'besondere Vorsicht walten lassen',
      uk: 'проявити особливу обережність',
    ),
    _LegalPhraseEntry(
      plPattern: 'szczególną ostrożność',
      en: 'extreme caution',
      de: 'besondere Vorsicht',
      uk: 'особлива обережність',
    ),
    _LegalPhraseEntry(
      plPattern: 'zatrzymać pojazd',
      en: 'stop the vehicle',
      de: 'das Fahrzeug anhalten',
      uk: 'зупинити транспортний засіб',
    ),
    _LegalPhraseEntry(
      plPattern: 'zabrania się',
      en: 'it is prohibited to',
      de: 'es ist verboten',
      uk: 'забороняється',
    ),
    _LegalPhraseEntry(
      plPattern: 'zabronione jest',
      en: 'it is prohibited',
      de: 'es ist verboten',
      uk: 'заборонено',
    ),
    _LegalPhraseEntry(
      plPattern: 'jest zabronione',
      en: 'is prohibited',
      de: 'ist verboten',
      uk: 'заборонено',
    ),
    _LegalPhraseEntry(
      plPattern: 'nie wolno',
      en: 'it is not allowed to',
      de: 'es ist nicht erlaubt',
      uk: 'не дозволяється',
    ),
    _LegalPhraseEntry(
      plPattern: 'dozwolone jest',
      en: 'it is permitted',
      de: 'es ist erlaubt',
      uk: 'дозволено',
    ),
    _LegalPhraseEntry(
      plPattern: 'autostradzie',
      plLabel: 'autostrada',
      en: 'motorway',
      de: 'Autobahn',
      uk: 'автомагістралі',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'autostrada',
      plLabel: 'autostrada',
      en: 'motorway',
      de: 'Autobahn',
      uk: 'автомагістраль',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'wyprzedzanie',
      plLabel: 'wyprzedzanie',
      en: 'overtaking',
      de: 'Überholen',
      uk: 'обгін',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'wyprzedzać',
      en: 'overtake',
      de: 'überholen',
      uk: 'обганяти',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'zawracanie',
      plLabel: 'zawracanie',
      en: 'U-turn',
      de: 'Wenden',
      uk: 'розворот',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'cofanie',
      plLabel: 'cofanie',
      en: 'reversing',
      de: 'Rückwärtsfahren',
      uk: 'рух заднім ходом',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'chodniku',
      plLabel: 'chodnik',
      en: 'pavement',
      de: 'Gehweg',
      uk: 'тротуарі',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'chodnik',
      plLabel: 'chodnik',
      en: 'pavement',
      de: 'Gehweg',
      uk: 'тротуар',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'pieszych',
      en: 'pedestrians',
      de: 'Fußgänger',
      uk: 'пішоходів',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'pieszy',
      en: 'pedestrian',
      de: 'Fußgänger',
      uk: 'пішохід',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'rowerzysta',
      en: 'cyclist',
      de: 'Radfahrer',
      uk: 'велосипедист',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'kierowca',
      en: 'driver',
      de: 'Fahrer',
      uk: 'водій',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'kierujący',
      en: 'driver',
      de: 'Fahrzeugführer',
      uk: 'водій',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'tramwaj',
      en: 'tram',
      de: 'Straßenbahn',
      uk: 'трамвай',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'zawsze',
      en: 'always',
      de: 'immer',
      uk: 'завжди',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'nigdy',
      en: 'never',
      de: 'niemals',
      uk: 'ніколи',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'ponieważ',
      en: 'because',
      de: 'weil',
      uk: 'оскільки',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'nakazuje',
      en: 'requires to',
      de: 'schreibt vor, zu',
      uk: 'зобов’язує',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'oznacza',
      en: 'means',
      de: 'bedeutet',
      uk: 'означає',
      wholeWord: true,
    ),
    _LegalPhraseEntry(
      plPattern: 'wynosi',
      en: 'is',
      de: 'beträgt',
      uk: 'становить',
      wholeWord: true,
    ),
  ];

  /// Zwraca pełne, zlokalizowane wyjaśnienie dla podanego [question] w języku [language].
  String localizedExplanationFor(
    QuestionModel question,
    AppLanguage language, {
    bool includePolishTermInParentheses = true,
  }) {
    return localizedExplanationFromText(
      explanationPl: question.explanationPl,
      language: language,
      questionTextPl: question.getQuestion('pl'),
      correctAnswer: question.correctAnswer,
      thematicCategory: question.thematicCategory,
      questionId: question.id,
      includePolishTermInParentheses: includePolishTermInParentheses,
    );
  }

  /// Zwraca zlokalizowane wyjaśnienie na podstawie surowego tekstu z kolumny
  /// `Podpowiedz` (`explanationPl`) oraz opcjonalnego kontekstu pytania.
  String localizedExplanationFromText({
    required String explanationPl,
    required AppLanguage language,
    String? questionTextPl,
    String? correctAnswer,
    String? thematicCategory,
    int? questionId,
    bool includePolishTermInParentheses = true,
  }) {
    final String rawPl = explanationPl.trim();
    final String contextText =
        '${questionTextPl ?? ''} $rawPl ${thematicCategory ?? ''}'.trim();

    if (language == AppLanguage.pl) {
      return _buildPolishExplanation(
        rawPl: rawPl,
        contextText: contextText,
        correctAnswer: correctAnswer,
        thematicCategory: thematicCategory,
      );
    }

    if (rawPl.isEmpty) {
      return _buildFallbackForeignExplanation(
        language: language,
        contextText: contextText,
        correctAnswer: correctAnswer,
        thematicCategory: thematicCategory,
        includePolishTermInParentheses: includePolishTermInParentheses,
      );
    }

    String translated = rawPl;

    // 1. Tłumaczenie struktury początkowej ("Tak. ..." / "Nie. ...").
    translated = _translateLeadingVerdict(translated, language);

    // 2. Zastępowanie kodów znaków drogowych placeholderami, aby słownik fraz
    // nie modyfikował polskiej nazwy znaku w nawiasie (PL: ...).
    final List<String> signPlaceholders = <String>[];
    translated = _replaceRoadSignCodesWithPlaceholders(
      translated,
      language,
      includePolishTermInParentheses: includePolishTermInParentheses,
      outPlaceholders: signPlaceholders,
    );

    // 3. Tłumaczenie kluczowych zwrotów kodeksowych i limitów prędkości.
    translated = _translateLegalPhrases(
      translated,
      language,
      includePolishTermInParentheses: includePolishTermInParentheses,
    );

    // Przywrócenie zlokalizowanych etykiet znaków z placeholderów.
    for (int i = 0; i < signPlaceholders.length; i++) {
      translated = translated.replaceAll(
        '\uE000SIGN_$i\uE001',
        signPlaceholders[i],
      );
    }

    // 4. Dopisanie podstawy prawnej, jeśli nie ma jej w treści.
    final String? legalBasis = _resolveLegalBasis(
      contextText: contextText,
      thematicCategory: thematicCategory,
      language: language,
    );
    if (legalBasis != null &&
        !_hasExplicitLegalRefRegex.hasMatch(translated)) {
      final String prefix = switch (language) {
        AppLanguage.en => 'Legal basis',
        AppLanguage.de => 'Rechtsgrundlage',
        AppLanguage.uk => 'Правова підстава',
        AppLanguage.pl => 'Podstawa prawna',
      };
      translated = '${_ensureSentenceEnd(translated)} $prefix: $legalBasis.';
    }

    return translated.trim();
  }

  String _buildPolishExplanation({
    required String rawPl,
    required String contextText,
    String? correctAnswer,
    String? thematicCategory,
  }) {
    String base = rawPl;
    if (base.isEmpty) {
      final List<String> codes = _extractSignCodes(contextText);
      if (codes.isNotEmpty) {
        final RoadSignModel? sign = _signRepository.getSignByCode(codes.first);
        if (sign != null) {
          final String desc = sign.descriptionPl.trim().isNotEmpty
              ? sign.descriptionPl.trim()
              : sign.namePl;
          base = 'Znak ${sign.code} (${sign.namePl}): $desc';
        }
      }
      if (base.isEmpty) {
        final String answerPart = (correctAnswer ?? '').trim().isNotEmpty
            ? 'Poprawna odpowiedź: ${correctAnswer!.trim()}. '
            : '';
        base = '${answerPart}Brak dodatkowego opisu w bazie CSV.';
      }
    }

    if (_hasExplicitLegalRefRegex.hasMatch(base)) {
      return base;
    }

    final String? legalBasis = _resolveLegalBasis(
      contextText: contextText,
      thematicCategory: thematicCategory,
      language: AppLanguage.pl,
    );
    if (legalBasis == null || legalBasis.isEmpty) {
      return base;
    }

    return '${_ensureSentenceEnd(base)} Podstawa prawna: $legalBasis.';
  }

  String _buildFallbackForeignExplanation({
    required AppLanguage language,
    required String contextText,
    String? correctAnswer,
    String? thematicCategory,
    required bool includePolishTermInParentheses,
  }) {
    final List<String> codes = _extractSignCodes(contextText);
    final StringBuffer out = StringBuffer();

    if ((correctAnswer ?? '').trim().isNotEmpty) {
      final String ans = _localizedCorrectAnswer(correctAnswer!, language);
      final String label = switch (language) {
        AppLanguage.en => 'Correct answer: $ans.',
        AppLanguage.de => 'Richtige Antwort: $ans.',
        AppLanguage.uk => 'Правильна відповідь: $ans.',
        AppLanguage.pl => 'Poprawna odpowiedź: $ans.',
      };
      out.write(label);
    }

    if (codes.isNotEmpty) {
      final RoadSignModel? sign = _signRepository.getSignByCode(codes.first);
      if (sign != null) {
        final String signLabel = _formatSignLabel(
          sign,
          language,
          includePolishTermInParentheses: includePolishTermInParentheses,
        );
        if (out.isNotEmpty) out.write(' ');
        out.write(signLabel);
        out.write('.');
      }
    }

    final String? legalBasis = _resolveLegalBasis(
      contextText: contextText,
      thematicCategory: thematicCategory,
      language: language,
    );
    if (legalBasis != null) {
      final String prefix = switch (language) {
        AppLanguage.en => 'Legal basis',
        AppLanguage.de => 'Rechtsgrundlage',
        AppLanguage.uk => 'Правова підстава',
        AppLanguage.pl => 'Podstawa prawna',
      };
      if (out.isNotEmpty) out.write(' ');
      out.write('$prefix: $legalBasis.');
    }

    if (out.isEmpty) {
      return switch (language) {
        AppLanguage.en => 'No additional explanation is available for this question.',
        AppLanguage.de => 'Für diese Frage liegt keine zusätzliche Erklärung vor.',
        AppLanguage.uk => 'Для цього питання немає додаткового пояснення.',
        AppLanguage.pl => 'Brak dodatkowego wyjaśnienia dla tego pytania.',
      };
    }
    return out.toString().trim();
  }

  String _translateLeadingVerdict(String text, AppLanguage language) {
    final Match? yesMatch = _leadingYesRegex.firstMatch(text);
    if (yesMatch != null) {
      final String replacement = switch (language) {
        AppLanguage.en => 'Yes',
        AppLanguage.de => 'Ja',
        AppLanguage.uk => 'Так',
        AppLanguage.pl => 'Tak',
      };
      final String sep = yesMatch.group(1) ?? '. ';
      final String punct = sep.contains(',') ? ', ' : '. ';
      return '$replacement$punct${text.substring(yesMatch.end).trimLeft()}';
    }

    final Match? noMatch = _leadingNoRegex.firstMatch(text);
    if (noMatch != null) {
      final String replacement = switch (language) {
        AppLanguage.en => 'No',
        AppLanguage.de => 'Nein',
        AppLanguage.uk => 'Ні',
        AppLanguage.pl => 'Nie',
      };
      final String sep = noMatch.group(1) ?? '. ';
      final String punct = sep.contains(',') ? ', ' : '. ';
      return '$replacement$punct${text.substring(noMatch.end).trimLeft()}';
    }

    return text;
  }

  String _replaceRoadSignCodesWithPlaceholders(
    String text,
    AppLanguage language, {
    required bool includePolishTermInParentheses,
    required List<String> outPlaceholders,
  }) {
    return text.replaceAllMapped(_signCodeWithPrefixRegex, (Match match) {
      final String rawCode = '${match.group(1)!.toUpperCase()}-${match.group(2)!}';
      final RoadSignModel? sign = _signRepository.getSignByCode(rawCode);
      final String resolved = sign == null
          ? rawCode
          : _formatSignLabel(
              sign,
              language,
              includePolishTermInParentheses: includePolishTermInParentheses,
            );
      final int idx = outPlaceholders.length;
      outPlaceholders.add(resolved);
      return '\uE000SIGN_$idx\uE001';
    });
  }

  String _formatSignLabel(
    RoadSignModel sign,
    AppLanguage language, {
    required bool includePolishTermInParentheses,
  }) {
    final String localizedName = sign.getLocalizedName(language.legacyIndex);
    final String signWord = switch (language) {
      AppLanguage.en => 'sign',
      AppLanguage.de => 'Zeichen',
      AppLanguage.uk => 'знак',
      AppLanguage.pl => 'znak',
    };
    if (language == AppLanguage.pl || !includePolishTermInParentheses) {
      return '$signWord ${sign.code} ($localizedName)';
    }
    if (localizedName.toLowerCase() == sign.namePl.toLowerCase()) {
      return '$signWord ${sign.code} (${sign.namePl})';
    }
    return '$signWord ${sign.code} ($localizedName / PL: ${sign.namePl})';
  }

  String _translateLegalPhrases(
    String text,
    AppLanguage language, {
    required bool includePolishTermInParentheses,
  }) {
    String result = text;
    for (final _LegalPhraseEntry entry in _legalPhrases) {
      final String escaped = RegExp.escape(entry.plPattern);
      final String pattern = entry.wholeWord ? '\\b$escaped\\b' : escaped;
      final RegExp regex = RegExp(pattern, caseSensitive: false);
      if (!regex.hasMatch(result)) continue;

      final String target = entry.translationFor(language);
      final String replacement =
          (includePolishTermInParentheses && entry.plLabel != null)
              ? '$target (${entry.plLabel})'
              : target;

      result = result.replaceAllMapped(regex, (Match match) {
        final String matched = match.group(0) ?? '';
        if (matched.isNotEmpty &&
            matched[0] == matched[0].toUpperCase() &&
            matched[0] != matched[0].toLowerCase() &&
            match.start == 0) {
          return _capitalizeFirst(replacement);
        }
        return replacement;
      });
    }
    return result;
  }

  String? _resolveLegalBasis({
    required String contextText,
    String? thematicCategory,
    required AppLanguage language,
  }) {
    final String lower = contextText.toLowerCase();
    for (final _LegalBasisRule rule in _legalBasisRules) {
      for (final String kw in rule.keywords) {
        if (lower.contains(kw)) {
          return rule.textFor(language);
        }
      }
    }

    if (_signCodeRegex.hasMatch(contextText) ||
        (thematicCategory ?? '').toLowerCase().contains('znak')) {
      return switch (language) {
        AppLanguage.pl =>
          'Rozporządzenie w sprawie znaków i sygnałów drogowych (Dz.U. 2019 poz. 2310)',
        AppLanguage.en =>
          'Regulation on Road Signs and Signals (Dz.U. 2019 item 2310)',
        AppLanguage.de =>
          'Verordnung über Verkehrszeichen und -signale (Dz.U. 2019 Pos. 2310)',
        AppLanguage.uk =>
          'Постанова про дорожні знаки та сигнали (Dz.U. 2019 поз. 2310)',
      };
    }

    return switch (language) {
      AppLanguage.pl => 'ustawa Prawo o ruchu drogowym (PoRD 2026)',
      AppLanguage.en => 'Polish Road Traffic Act (PoRD 2026)',
      AppLanguage.de => 'Polnisches Straßenverkehrsgesetz (PoRD 2026)',
      AppLanguage.uk => 'Закон Польщі про дорожній рух (PoRD 2026)',
    };
  }

  List<String> _extractSignCodes(String text) {
    final List<String> codes = <String>[];
    for (final Match m in _signCodeRegex.allMatches(text)) {
      final String code = '${m.group(1)!.toUpperCase()}-${m.group(2)!}';
      if (!codes.contains(code)) {
        codes.add(code);
      }
    }
    return codes;
  }

  String _localizedCorrectAnswer(String raw, AppLanguage language) {
    final String norm = raw.trim().toLowerCase();
    if (norm == 'tak') {
      return switch (language) {
        AppLanguage.en => 'Yes',
        AppLanguage.de => 'Ja',
        AppLanguage.uk => 'Так',
        AppLanguage.pl => 'Tak',
      };
    }
    if (norm == 'nie') {
      return switch (language) {
        AppLanguage.en => 'No',
        AppLanguage.de => 'Nein',
        AppLanguage.uk => 'Ні',
        AppLanguage.pl => 'Nie',
      };
    }
    return raw.trim();
  }

  static String _ensureSentenceEnd(String text) {
    final String trimmed = text.trim();
    if (trimmed.isEmpty) return trimmed;
    final String last = trimmed[trimmed.length - 1];
    if (last == '.' || last == '!' || last == '?') {
      return trimmed;
    }
    return '$trimmed.';
  }

  static String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}
