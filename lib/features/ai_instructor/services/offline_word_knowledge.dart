import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/models/ai_instructor_models.dart';
import 'package:nauka_jazdy/features/knowledge/services/legal_article_citation_resolver.dart';
import 'package:nauka_jazdy/features/signs/services/question_sign_linker_service.dart';
import 'package:nauka_jazdy/features/signs/services/road_sign_insights_service.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Zbiór 4-języcznych wyjaśnień przypisanych do konkretnego zagadnienia Kodeksu Drogowego.
@immutable
class WordRuleTopic {
  final String id;
  final List<String> categoryKeywords;
  final List<String> contentKeywords;
  final String citedLaw;
  final List<String> relatedSignCodes;
  final ({String pl, String en, String de, String uk}) simpleExplanation;
  final ({String pl, String en, String de, String uk}) legalDetails;
  final ({String pl, String en, String de, String uk}) examTraps;
  final ({String pl, String en, String de, String uk}) practicalCarTip;

  const WordRuleTopic({
    required this.id,
    required this.categoryKeywords,
    required this.contentKeywords,
    required this.citedLaw,
    this.relatedSignCodes = const <String>[],
    required this.simpleExplanation,
    required this.legalDetails,
    required this.examTraps,
    required this.practicalCarTip,
  });
}

/// Wynik analizy kontekstowej pytania egzaminacyjnego WORD w trybie offline.
@immutable
class OfflineQuestionAnalysis {
  final WordRuleTopic? primaryTopic;
  final WordRuleTopic? secondaryTopic;
  final List<String> detectedSignCodes;
  final List<RoadSignModel> resolvedSigns;
  final bool hasDoubleNegationTrap;
  final bool hasWeightWarning3Pts;
  final List<String> highlightedNumbers;
  final String resolvedLawCitation;
  final LegalCitation legalCitation;

  const OfflineQuestionAnalysis({
    this.primaryTopic,
    this.secondaryTopic,
    this.detectedSignCodes = const <String>[],
    this.resolvedSigns = const <RoadSignModel>[],
    required this.hasDoubleNegationTrap,
    required this.hasWeightWarning3Pts,
    this.highlightedNumbers = const <String>[],
    required this.resolvedLawCitation,
    required this.legalCitation,
  });
}

/// Baza wiedzy regułowo-kontekstowej dla polskiego egzaminu WORD (offline).
abstract final class OfflineWordKnowledge {
  static final RegExp _hyphenSignRegex = RegExp(
    r'\b([ABCDFGPRST]-\d{1,3}[a-z]?)\b',
    caseSensitive: false,
  );
  static final RegExp _shortSignRegex = RegExp(r'\b(SB|ST|AT|BT)\b');
  static final RegExp _numberUnitRegex = RegExp(
    r'\b(\d+(?:[.,]\d+)?\s*(?:km/h|m|cm|mm|kg|t|‰|%|lat|lata|mies\.?|min|s|pkt|zł|pln))\b',
    caseSensitive: false,
  );
  static final RegExp _lawCitationRegex = RegExp(
    r'((?:Art\.|§)\s*\d+[a-z]?(?:\s*(?:ust\.|pkt)\s*\d+)*(?:\s*(?:PRD|KK|KW|Rozp\.))?)',
    caseSensitive: false,
  );

  /// Wyciąga kody znaków drogowych obecne w podanym tekście lub wynikające z nazw kluczowych.
  static List<String> extractSignCodes(String text, {bool includeSemantic = true}) {
    final Set<String> codes = <String>{};
    for (final match in _hyphenSignRegex.allMatches(text)) {
      final raw = match.group(1);
      if (raw == null) continue;
      codes.add(_canonicalSignCode(raw));
    }
    for (final match in _shortSignRegex.allMatches(text)) {
      final raw = match.group(1);
      if (raw != null) codes.add(raw);
    }

    if (includeSemantic) {
      final String lower = text.toLowerCase();
      for (final entry in _semanticSignHints.entries) {
        if (lower.contains(entry.key)) {
          codes.add(entry.value);
        }
      }
    }

    return List<String>.unmodifiable(codes);
  }

  static String? extractLawCitation(String text) {
    final match = _lawCitationRegex.firstMatch(text);
    return match?.group(1)?.trim();
  }

  static List<String> extractNumbers(String text) {
    final Set<String> found = <String>{};
    for (final m in _numberUnitRegex.allMatches(text)) {
      final val = m.group(1)?.trim();
      if (val != null && val.isNotEmpty) {
        found.add(val);
      }
    }
    return List<String>.unmodifiable(found);
  }

  static String _canonicalSignCode(String raw) {
    final upper = raw.trim().toUpperCase();
    final parts = upper.split('-');
    if (parts.length == 2 && parts[1].length > 1) {
      final last = parts[1][parts[1].length - 1];
      if (last == 'A' || last == 'B' || last == 'C' || last == 'D') {
        final digits = parts[1].substring(0, parts[1].length - 1);
        if (int.tryParse(digits) != null) {
          return '${parts[0]}-$digits${last.toLowerCase()}';
        }
      }
    }
    return upper;
  }

  /// Wzbogaca surową analizę pytania o wykryte znaki z repozytorium, tematy i pułapki.
  static OfflineQuestionAnalysis analyze(
    AiQuestionContext context, {
    required String userMessage,
    RoadSignRepository? signRepository,
  }) {
    final String corpus = <String>[
      context.thematicCategory,
      context.questionTextPl ?? context.questionText,
      ...context.optionsPl,
      ...context.answerOptions,
      context.explanationPl,
      userMessage,
    ].join(' ');
    final String lower = corpus.toLowerCase();

    final RoadSignRepository? repo = signRepository ??
        (RoadSignRepository.instance.isInitialized
            ? RoadSignRepository.instance
            : null);

    // 1. Automatyczne powiązanie z QuestionSignLinkerService + ekstrakcja z korpusu.
    final List<RoadSignModel> resolvedSigns = <RoadSignModel>[];
    final Set<String> signCodeSet = <String>{};
    if (repo != null && repo.isInitialized) {
      final QuestionSignLinkerService linker =
          QuestionSignLinkerService.withRepository(repo);
      final List<RoadSignModel> linkedSigns = linker.findRelatedSignsForAiContext(
        context,
        maxResults: 4,
      );
      for (final sign in linkedSigns) {
        if (!resolvedSigns.contains(sign)) {
          resolvedSigns.add(sign);
        }
        signCodeSet.add(sign.code);
      }
    }

    final List<String> extractedCodes = extractSignCodes(corpus);
    for (final code in extractedCodes) {
      signCodeSet.add(code);
      if (repo != null && repo.isInitialized) {
        final RoadSignModel? sign =
            repo.getSignByCode(code) ?? repo.getSignByCode(code.toUpperCase());
        if (sign != null && !resolvedSigns.contains(sign)) {
          resolvedSigns.add(sign);
        }
      }
    }
    final List<String> signCodes = List<String>.unmodifiable(signCodeSet);

    // Punktacja wszystkich reguł tematycznych (kategoria + słowa kluczowe + wykryte znaki).
    final List<({WordRuleTopic topic, int score})> scored =
        <({WordRuleTopic topic, int score})>[];
    final String categoryLower = context.thematicCategory.toLowerCase();

    for (final topic in wordRuleTopics) {
      int score = 0;
      for (final ck in topic.categoryKeywords) {
        if (categoryLower.contains(ck)) {
          score += 45;
        }
      }
      for (final kw in topic.contentKeywords) {
        if (lower.contains(kw)) {
          score += 14;
        }
      }
      for (final code in signCodes) {
        if (topic.relatedSignCodes.contains(code) ||
            topic.relatedSignCodes.contains(code.toUpperCase())) {
          score += 18;
        }
      }
      if (score > 0) {
        scored.add((topic: topic, score: score));
      }
    }

    scored.sort((a, b) => b.score.compareTo(a.score));

    final WordRuleTopic? primary = scored.isNotEmpty ? scored.first.topic : null;
    final WordRuleTopic? secondary = scored.length > 1 && scored[1].score >= 28
        ? scored[1].topic
        : null;

    final String questionLower =
        (context.questionTextPl ?? context.questionText).toLowerCase();
    final bool hasDoubleNegation = questionLower.contains('zabrania') ||
        questionLower.contains('nie wolno') ||
        questionLower.contains('nie masz prawa') ||
        questionLower.contains('mimo ') ||
        lower.contains('nie dotyczy');

    final List<String> numbers = extractNumbers(corpus);

    // 2. Konkretny artykuł z LegalArticleCitationResolver (PoRD 2026 & ZSD).
    final LegalCitation legalCitation =
        LegalArticleCitationResolver.instance.resolve(
      questionTextPl: context.questionTextPl ?? context.questionText,
      explanationPl: context.explanationPl,
      thematicCategory: context.thematicCategory,
      detectedSignCodes: signCodes,
    );

    final String resolvedLaw;
    if (primary != null &&
        !legalCitation.articleRef.contains(primary.citedLaw)) {
      resolvedLaw = '${legalCitation.articleRef} (${primary.citedLaw})';
    } else {
      resolvedLaw = legalCitation.articleRef;
    }

    return OfflineQuestionAnalysis(
      primaryTopic: primary,
      secondaryTopic: secondary,
      detectedSignCodes: signCodes,
      resolvedSigns: List<RoadSignModel>.unmodifiable(resolvedSigns),
      hasDoubleNegationTrap: hasDoubleNegation,
      hasWeightWarning3Pts: context.points >= 3,
      highlightedNumbers: numbers,
      resolvedLawCitation: resolvedLaw,
      legalCitation: legalCitation,
    );
  }

  /// Opisuje wykryty znak drogowy w wybranym języku (z repozytorium lub z wbudowanej bazy).
  static String? describeSign(
    String code, {
    RoadSignModel? model,
    required AppLanguage language,
  }) {
    final String upper = code.toUpperCase();
    final String? builtIn = _builtInSignSummaries[code] ?? _builtInSignSummaries[upper];
    if (model != null) {
      final insight = getWordInsightForSign(model);
      final name = model.getLocalizedName(language.legacyIndex);
      if (language == AppLanguage.pl) {
        final String extra = insight.trapHighlight ?? insight.meaningSummary;
        return extra.isNotEmpty
            ? '**${model.code} ($name):** $extra'
            : '**${model.code}:** $name';
      }
      return '**${model.code}:** $name';
    }
    if (builtIn != null && language == AppLanguage.pl) {
      return '**$code:** $builtIn';
    }
    if (builtIn != null) {
      return '**$code** (${T.pick(pl: "znak drogowy", en: "road sign", de: "Verkehrszeichen", uk: "дорожній знак", language: language)})';
    }
    return null;
  }

  static const Map<String, String> _semanticSignHints = <String, String>{
    'zakaz zatrzymywania': 'B-36',
    'zakaz postoju': 'B-35',
    'ustąp pierwszeństwa': 'A-7',
    'znak stop': 'B-20',
    'droga z pierwszeństwem': 'D-1',
    'koniec drogi z pierwszeństwem': 'D-2',
    'łamane pierwszeństwo': 'T-6a',
    'tabliczką t-6': 'T-6a',
    'strefa zamieszkania': 'D-40',
    'koniec strefy zamieszkania': 'D-41',
    'obszar zabudowany': 'D-42',
    'koniec obszaru zabudowanego': 'D-43',
    'strefa ruchu': 'D-52',
    'droga jednokierunkowa': 'D-3',
    'zakaz ruchu': 'B-1',
    'zakaz wjazdu': 'B-2',
    'zakaz skręcania w lewo': 'B-21',
    'zakaz zawracania': 'B-23',
    'zakaz wyprzedzania': 'B-25',
    'strefa ograniczonej prędkości': 'B-43',
    'podwójna ciągła': 'P-4',
    'podwójnej ciągłej': 'P-4',
    'pojedyncza ciągła': 'P-2',
    'zielona strzałka': 'S-2',
    'sygnalizator kierunkowy': 'S-3',
    'krzyż św. andrzeja': 'G-3',
    'ruchu okrężnym': 'C-12',
    'droga ekspresowa': 'D-7',
    'autostrada': 'D-9',
    'przejście dla pieszych': 'D-6',
    'przejazd dla rowerzystów': 'D-6a',
    'powierzchnia wyłączona': 'P-21',
  };

  static const Map<String, String> _builtInSignSummaries = <String, String>{
    'B-1':
        'Zakaz ruchu w obu kierunkach — dotyczy wszystkich pojazdów (chyba że tabliczka T-22 zwalnia rowery).',
    'B-2':
        'Zakaz wjazdu — nie wjeżdżaj od strony tego znaku (najczęściej na wlocie drogi jednokierunkowej).',
    'B-33':
        'Ograniczenie prędkości — obowiązuje do odwołania lub najbliższego skrzyżowania (chyba że stoi pod D-42 lub w strefie B-43).',
    'B-43':
        'Strefa ograniczonej prędkości — limit obowiązuje na całym obszarze aż do znaku B-44 (skrzyżowania go NIE odwołują!).',
    'B-35':
        'Zakaz postoju (> 1 minuty). Krótkie zatrzymanie do 1 min np. dla pasażera jest dozwolone.',
    'B-36':
        'Zakaz zatrzymywania się nawet na 1 sekundę (na jezdni, chodniku i poboczu po stronie znaku).',
    'B-20':
        'STOP — obowiązek całkowitego zatrzymania pojazdu przed linią P-12 lub w miejscu widoczności.',
    'B-21':
        'Zakaz skręcania w lewo — na najbliższym skrzyżowaniu ZABRANIA RÓWNIEŻ zawracania!',
    'B-23':
        'Zakaz zawracania — zabrania zawracania do skrzyżowania włącznie, ale pozwala skręcić w lewo.',
    'B-25':
        'Zakaz wyprzedzania pojazdów silnikowych wielośladowych (można wyprzedzić rower lub motocykl jednośladowy bez przekraczania P-4).',
    'A-5':
        'Skrzyżowanie dróg równorzędnych — obowiązuje zasada prawej ręki oraz bezwzględne pierwszeństwo tramwaju.',
    'A-7':
        'Ustąp pierwszeństwa — nie wymusza bezwzględnego zatrzymania kół, jeśli droga poprzeczna jest pusta.',
    'A-9':
        'Przejazd kolejowy z zaporami — zachowaj szczególną ostrożność i nie wjeżdżaj, gdy zapory opadają lub czerwone światło miga.',
    'A-10':
        'Przejazd kolejowy bez zapór — upewnij się wzrokowo z obu stron, że nie nadjeżdża pociąg.',
    'D-1': 'Droga z pierwszeństwem — obowiązuje aż do znaku D-2.',
    'D-2': 'Koniec drogi z pierwszeństwem — od tego miejsca uważaj na A-7/B-20 lub skrzyżowania równorzędne.',
    'D-3': 'Droga jednokierunkowa — obowiązuje bezwzględny zakaz zawracania.',
    'D-6': 'Przejście dla pieszych — ustąp pieszemu wchodzącemu i znajdującemu się na przejściu, zakaz wyprzedzania!',
    'D-6a': 'Przejazd dla rowerzystów — ustąp rowerzyście i nie wyprzedzaj na przejeździe ani bezpośrednio przed nim.',
    'D-6b': 'Przejście dla pieszych i przejazd dla rowerzystów — obserwuj zarówno pieszych, jak i nadjeżdżające rowery/hulajnogi.',
    'D-40':
        'Strefa zamieszkania — max 20 km/h, bezwzględne pierwszeństwo pieszych, wyjazd = włączanie się do ruchu.',
    'D-41':
        'Koniec strefy zamieszkania — wyjeżdżając z niej, WŁĄCZASZ SIĘ DO RUCHU (ustępujesz wszystkim z lewej i prawej!).',
    'D-42': 'Obszar zabudowany — limit prędkości 50 km/h przez całą dobę (brak wyższego limitu w nocy!).',
    'D-43': 'Koniec obszaru zabudowanego — poza miastem limit wraca do 90 km/h (chyba że znaki stanowią inaczej).',
    'D-52': 'Strefa ruchu — na drodze wewnętrznej obowiązują w pełni przepisy PoRD, w tym znaki i punkty karne.',
    'C-12':
        'Ruch okrężny — z A-7 ustępujesz jadącym po rondzie; sam C-12 oznacza rondo równorzędne.',
    'S-2':
        'Warunkowy skręt (zielona strzałka) — ZAWSZE zatrzymaj się przed sygnalizatorem i ustąp pieszym oraz pojazdom na zielonym.',
    'S-3':
        'Sygnalizator kierunkowy (bezkolizyjny) — nie przecinasz toru pieszych ani aut na zielonym, ale strzałka w lewo zabrania zawracania.',
    'P-2': 'Linia pojedyncza ciągła — zakaz przejeżdżania i najeżdżania.',
    'P-4': 'Linia podwójna ciągła — bezwzględny zakaz przejeżdżania i najeżdżania.',
    'P-10': 'Znak poziomy przejście dla pieszych — zakaz zatrzymania na przejściu i <10 m przed nim.',
    'P-12': 'Linia bezwzględnego zatrzymania (STOP) — koła muszą stanąć całkowicie przed linią.',
    'P-14': 'Linia warunkowego zatrzymania — zatrzymujesz się przed nią przy czerwonym, S-2 lub gdy ustępujesz pierwszeństwa.',
    'P-21': 'Powierzchnia wyłączona z ruchu — bezwzględny zakaz wjazdu i zatrzymywania się na niej.',
    'G-3': 'Krzyż św. Andrzeja — przejazd kolejowy jednotorowy.',
    'G-4': 'Podwójny krzyż św. Andrzeja — przejazd wielotorowy (sprawdź drugi tor!).',
    'T-6a': 'Tabliczka wskazująca rzeczywisty przebieg drogi z pierwszeństwem (łamanej).',
  };

  /// Kompletny zestaw reguł prawnych i egzaminacyjnych pokrywający wszystkie działy DANE1.csv.
  static const List<WordRuleTopic> wordRuleTopics = <WordRuleTopic>[
    WordRuleTopic(
      id: 'police',
      categoryKeywords: ['osoby uprawnione', 'uprawnione'],
      contentKeywords: ['policjant', 'kierując', 'uprawnion', 'lizak', 'postaw', 'tarcz'],
      citedLaw: 'Art. 5 ust. 1–2 oraz Art. 6 PRD, § 108 Rozp. MSWiA ws. kierowania ruchem',
      simpleExplanation: (
        pl: 'Na samej górze hierarchii drogowej stoi **policjant (osoba kierująca ruchem)**. Gdy stoi do Ciebie **przodem lub tyłem**, masz bezwzględny **STOP** — nawet jeśli pali się zielone światło. Gdy stoi **bokiem** (lub wyprostowanym ramieniem otwiera kierunek), możesz jechać.',
        en: 'A traffic officer stands at the very **top of road hierarchy**. Facing **toward or away from you** means mandatory **STOP** — even on green! Standing **sideways** allows entry.',
        de: 'Der Verkehrspolizist steht an der **Spitze der Hierarchie**. Steht er mit **Front oder Rücken** zu dir: absolutes **HALT** — auch bei Grün! Steht er **seitlich**: freie Fahrt.',
        uk: 'Регулювальник стоїть на **найвищому рівні пріоритету**. Положення **обличчям або спиною** до тебе означає суворий **СТОП** — навіть на зелене світло! Положення **боком** дозволяє рух.',
      ),
      legalDetails: (
        pl: 'Art. 5 PRD ustanawia ścisłą hierarchię: **1. Kierujący ruchem > 2. Sygnalizacja świetlna > 3. Znaki drogowe > 4. Przepisy ogólne (prawa ręka)**. Podniesiona ręka policjanta nakazuje zatrzymanie wszystkim, którzy nie wjechali jeszcze na skrzyżowanie.',
        en: 'Art. 5 of the Polish Road Traffic Act sets the strict hierarchy: **1. Traffic officer > 2. Traffic lights > 3. Road signs > 4. General rules**. A raised hand requires stopping unless braking safely is impossible.',
        de: 'Art. 5 StVO (PRD) regelt: **1. Polizist > 2. Ampel > 3. Verkehrszeichen > 4. Allgemeine Regeln**. Erhobener Arm heißt Anhalten.',
        uk: 'Ст. 5 Закону PRD встановлює сувору ієрархію: **1. Регулювальник > 2. Світлофор > 3. Знаки > 4. Загальні правила**. Піднята рука вимагає зупинки.',
      ),
      examTraps: (
        pl: '• Klasyczna pułapka WORD: na nagraniu pali się **zielone światło**, ale policjant stoi **przodem/tyłem** — wtedy NIE WOLNO wjechać!\n• Kierujący ruchem może zatrzymać pojazd także „lizakiem” (tarczą do zatrzymywania).',
        en: '• Classic WORD trap: a **green light** is glowing, yet the officer faces you — you MUST STOP!\n• Look closely at arm position: sideways = clear to go.',
        de: '• Klassische WORD-Falle: **Grüne Ampel**, aber Polizist zeigt Front/Rücken — Einfahrt **verboten**!',
        uk: '• Класична пастка WORD: горить **зелене світло**, але регулювальник стоїть обличчям чи спиною — в’їзд **ЗАБОРОНЕНО**!',
      ),
      practicalCarTip: (
        pl: 'Zbliżając się do skrzyżowania z policjantem, zignoruj kolor na sygnalizatorze i patrz wyłącznie na jego tułów oraz ręce: przód/tył = zatrzymaj się przed linią, bok = jedź płynnie, pamiętając o ustąpieniu pieszym przy skręcie.',
        en: 'Ignore the traffic lights and watch only the officer’s torso and arms: front/back = stop before the line, sideways = proceed smoothly while yielding to pedestrians when turning.',
        de: 'Ignoriere die Ampel und achte nur auf den Polizisten: Front/Rücken = vor der Linie halten, seitlich = zügig fahren.',
        uk: 'Ігноруй світлофор і дивись лише на тулуб та руки регулювальника: обличчя/спина = стій перед лінією, боком = рушай плавно.',
      ),
    ),
    WordRuleTopic(
      id: 'traffic_lights',
      categoryKeywords: ['sygnalizacja świetlna'],
      contentKeywords: ['sygnal', 's-1', 's-2', 's-3', 'strzałk', 'żółt', 'pulsuj', 'warunkow'],
      citedLaw: 'Art. 5 PRD oraz § 95–98 Rozp. w sprawie znaków i sygnałów drogowych',
      relatedSignCodes: ['S-1', 'S-2', 'S-3'],
      simpleExplanation: (
        pl: 'Światła kierują ruchem przed znakami pionowymi. Przy **zielonej strzałce warunkowej (S-2)** najpierw **zatrzymujesz koła do zera**, puszczasz pieszych i auta jadące na zielonym, a dopiero potem skręcasz. Na sygnalizatorze kierunkowym (**S-3**) jedziesz bezkolizyjnie.',
        en: 'Traffic lights override priority signs. At a **green conditional arrow (S-2)** you must make a **full stop**, yield to pedestrians and green-light traffic, then turn.',
        de: 'Ampeln stehen über Vorfahrtsschildern. Bei dem **grünen Pfeilsignal (S-2)** gilt: **vollständig anhalten**, Fußgänger und Querverkehr durchlassen, dann abbiegen.',
        uk: 'Світлофори мають перевагу над знаками пріоритету. На **зелену додаткову стрілку (S-2)** потрібно **повністю зупинитися**, пропустити пішоходів і транспорт на основне зелене.',
      ),
      legalDetails: (
        pl: '• **§ 95**: czerwone + żółte razem = za chwilę zapali się zielone (jeszcze stój!).\n• **§ 96 (S-2)**: obowiązkowe zatrzymanie przed sygnalizatorem / linią P-14.\n• **§ 97 (S-3)**: kierunkowy ruch bezkolizyjny; S-3 w lewo **zabrania zawracania**!',
        en: '• **§ 95**: Red + yellow together means wait — green is next.\n• **§ 96 (S-2)**: Mandatory stop before signal.\n• **§ 97 (S-3)**: Protected turn; left-only S-3 **prohibits U-turns**.',
        de: '• **§ 95**: Rot + Gelb = gleich wird es Grün (noch warten!).\n• **§ 96 (S-2)**: Pflichthalt vor der Haltelinie.\n• **§ 97 (S-3)**: Geschützte Phase, Wendeverbot bei Links-Pfeil.',
        uk: '• **§ 95**: Червоний + жовтий = зараз увімкнеться зелений (стій!).\n• **§ 96 (S-2)**: Обов’язкова зупинка.\n• **§ 97 (S-3)**: Безконфліктна фаза; стрілка ліворуч забороняє розворот.',
      ),
      examTraps: (
        pl: '• **Migające żółte** = sygnalizacja wyłączona/ostrzegawcza -> patrz na znaki, a przy ich braku na **prawą rękę**!\n• Na **S-2** brak pełnego zatrzymania przed linią P-14 to natychmiastowe oblanie egzaminu praktycznego i błąd na teorii.',
        en: '• **Flashing amber**: follow priority signs or the right-hand rule.\n• Failing to come to a **dead stop** at an S-2 green arrow is a classic failure point.',
        de: '• **Gelbes Blinklicht**: Vorfahrtsschilder bzw. Rechts-vor-Links gelten.\n• Am **S-2-Pfeil** ist ein voller Stopp Pflicht!',
        uk: '• **Миготливий жовтий**: керуйся знаками або правилом правої руки.\n• На **стрілці S-2** повна зупинка до стоп-лінії є обов’язковою!',
      ),
      practicalCarTip: (
        pl: 'Na zielonej strzałce S-2 zatrzymaj koła na 100% do zera (wciśnij sprzęgło i hamulec, policz w myślach „raz-dwa”) przed linią P-14, rozejrzyj się za pieszymi i autami z lewej, i dopiero wtedy ruszaj — nawet jeśli za Tobą ktoś trąbi!',
        en: 'At an S-2 arrow, bring the wheels to a 100% dead stop before the P-14 line, count "one-two", check pedestrians and cross traffic, and only then turn.',
        de: 'Am S-2-Pfeil Räder vor der P-14-Linie komplett zum Stillstand bringen, kurz schauen, dann erst abbiegen.',
        uk: 'На стрілці S-2 повністю зупини колеса перед лінією P-14, порахуй «раз-два», перевір пішоходів і лише тоді рушай.',
      ),
    ),
    WordRuleTopic(
      id: 'tram',
      categoryKeywords: ['pierwszeństwo'],
      contentKeywords: ['tramwaj', 'szynow', 'pętl', 'zajezdni', 'przystan'],
      citedLaw: 'Art. 25 ust. 1–3, Art. 26 ust. 6 oraz Art. 17 ust. 1 PRD',
      simpleExplanation: (
        pl: 'W Polsce **tramwaj ma szczególne przywileje**: na skrzyżowaniu **równorzędnym** jedzie ZAWSZE pierwszy (nawet gdy masz go po swojej lewej!). Gdy skręcasz na tej samej zielonej fazie świateł (S-1) i przecinasz tory tramwaju jadącego prosto — **ustępujesz tramwajowi**.',
        en: 'In Poland, a **tram** goes FIRST at an **uncontrolled equal intersection** (even if approaching from your left!). Also yield when turning across a straight-going tram on the same green light.',
        de: 'In Polen hat die **Straßenbahn** an gleichrangigen Kreuzungen **immer Vorfahrt** (auch von links!). Beim Abbiegen über Gleise bei gleichem Grün musst du warten.',
        uk: 'У Польщі **трамвай** на рівнозначному перехресті має **перевагу незалежно від напрямку** (навіть зліва!). При повороті на однакове зелене світло також пропускаєш трамвай.',
      ),
      legalDetails: (
        pl: '• **Art. 25 ust. 2 PRD**: Na skrzyżowaniu równorzędnym nie stosuje się zasady prawej ręki wobec pojazdu szynowego.\n• **WYJĄTEK (Art. 17 ust. 1)**: Tramwaj **wyjeżdżający z pętli lub zajezdni** włącza się do ruchu i **traci pierwszeństwo**!\n• Znak **A-7 / czerwone światło** obowiązuje również motorniczego.',
        en: '• **Art. 25(2) PRD**: Rail vehicles bypass the right-hand rule at equal intersections.\n• **EXCEPTION (Art. 17)**: A tram leaving a **depot or loop** is merging and must YIELD.',
        de: '• **Art. 25 Abs. 2 PRD**: Schienenfahrzeuge haben an gleichrangigen Kreuzungen Vorrang.\n• **AUSNAHME (Art. 17)**: Ausfahrt aus Depot/Wendeschleife muss warten.',
        uk: '• **Ст. 25(2) PRD**: Трамвай не підпорядковується перешкоді справа на рівнозначному перехресті.\n• **ВИНЯТОК (Ст. 17)**: Виїзд із депо чи розворотного кільця — трамвай пропускає всіх.',
      ),
      examTraps: (
        pl: '• Sprawdź 3 rzeczy: 1) Czy to skrzyżowanie równorzędne? 2) Czy tramwaj ma znak **A-7** lub sygnalizator dla tramwajów? 3) Czy nie ma na nagraniu przystanku **bez wysepki** (wtedy stajesz i puszczasz pasażerów!).',
        en: '• Check 3 clues: 1) Equal intersection? 2) Does the tram have a Yield (**A-7**) sign? 3) Is there a tram stop **without a safety island** (stop for boarding passengers!)?',
        de: '• Prüfe 3 Fallen: 1) Gleichrangig? 2) Hat die Tram A-7? 3) Haltestelle **ohne Verkehrsinsel** -> Anhalten!',
        uk: '• Перевір 3 деталі: 1) Рівнозначне перехрестя? 2) Чи є перед трамваєм A-7? 3) Чи є зупинка **без острівця безпеки** (тоді зупинися для пасажирів!).',
      ),
      practicalCarTip: (
        pl: 'Przed każdym przecięciem torowiska (szczególnie przy skręcie na zielonym S-1 lub zjeździe z ronda) spójrz w lusterko boczne i przez ramię w martwe pole — tramwaj ma długą drogę hamowania i na równorzędnym zawsze puszcza się go przodem.',
        en: 'Before crossing tram tracks (especially turning on S-1 or exiting a roundabout), check your side mirror and blind spot — never cut off an approaching tram.',
        de: 'Vor dem Queren von Gleisen immer Schulterblick + Spiegel prüfen, um keine Straßenbahn zu schneiden.',
        uk: 'Перед перетином трамвайних колій завжди перевіряй дзеркало та сліпу зону — трамвай має довгий гальмівний шлях.',
      ),
    ),
    WordRuleTopic(
      id: 'priority_intersections',
      categoryKeywords: ['pierwszeństwo przejazdu'],
      contentKeywords: [
        'pierwszeńst',
        'równorzędn',
        'praw',
        't-6',
        'łaman',
        'naprzeciw',
        'skręca',
      ],
      citedLaw: 'Art. 25 PRD oraz § 5 i § 36 Rozp. w sprawie znaków i sygnałów drogowych',
      relatedSignCodes: ['D-1', 'A-7', 'B-20', 'T-6a', 'A-5'],
      simpleExplanation: (
        pl: 'Kolejność zależy od znaków: na skrzyżowaniu ze znakami **D-1 / A-7** patrz na grubą linię na tabliczce **T-6a** (kto jedzie grubą linią, ma pierwszeństwo przed podporządkowanymi). Gdy **nie ma znaków**, obowiązuje **zasada prawej ręki**: przepuszczasz pojazdy nadjeżdżające z Twojej prawej strony (i tramwaje). Skręcając w lewo — puszczasz jadących z naprzeciwka prosto lub w prawo.',
        en: 'Follow **D-1 / A-7** signs and **T-6a** bold priority lines first. Without priority signs, use the **right-hand rule** (yield to vehicles from your right, plus trams). When turning left, yield to oncoming straight/right traffic.',
        de: 'Prüfe zuerst **D-1 / A-7** und die fette Linie auf **T-6a**. Ohne Schilder gilt **Rechts vor Links** (+ Straßenbahn). Linksabbieger lassen Gegenverkehr (geradeaus/rechts) vor.',
        uk: 'Спочатку дивись на знаки **D-1 / A-7** та товсту лінію на **T-6a**. Без знаків діє **правило правої руки** (пропускаєш транспорт справа + трамвай). Повертаючи ліворуч — пропускаєш зустрічних прямо і праворуч.',
      ),
      legalDetails: (
        pl: '• **Art. 25 ust. 1 PRD**: Zasada prawej ręki na skrzyżowaniu równorzędnym.\n• **Art. 25 ust. 1 (kierunek przeciwny)**: Skręcający w lewo ustępuje nadjeżdżającemu z kierunku przeciwnego prosto lub skręcającemu w prawo.\n• **§ 36 (Rondo C-12)**: Sam **C-12** = prawa ręka (wjeżdżający z prawej ma pierwszeństwo!); **C-12 + A-7** = pierwszeństwo mają będący na rondzie.',
        en: '• **Art. 25(1) PRD**: Right-hand rule & yielding when turning left.\n• **§ 36 (C-12 Roundabout)**: **C-12 + A-7** means traffic on the roundabout has priority; **C-12 alone** means entering traffic from the right has priority!',
        de: '• **Art. 25(1) PRD**: Rechts-vor-Links & Gegenverkehr bei Linksabbiegen.\n• **§ 36 (C-12 Kreisverkehr)**: **C-12 + A-7** = Kreis hat Vorfahrt; **C-12 allein** = Rechts-vor-Links!',
        uk: '• **Ст. 25(1) PRD**: Перешкода справа та пропуск зустрічних при повороті ліворуч.\n• **§ 36 (Кільце C-12)**: **C-12 + A-7** — перевага на колі; сам **C-12** — діє правило правої руки!',
      ),
      examTraps: (
        pl: '• Na **łamanym pierwszeństwie (T-6a)** pamiętaj o **kierunkowskazie**, nawet jeśli jedziesz dalej drogą z pierwszeństwem (skręcasz w lewo lub w prawo z kursu prostego)!\n• Gdy oba auta znajdują się na równorzędnych lub obu podporządkowanych drogach — stosujesz między nimi zasadę prawej ręki!',
        en: '• At **broken priority (T-6a)** you MUST signal whenever you turn, even if staying on the priority road!\n• Between two vehicles both on secondary (A-7) roads, apply the right-hand rule.',
        de: '• Bei **abknickender Vorfahrt (T-6a)** IMMER blinken beim Abbiegen!\n• Zwischen zwei Wartepflichtigen (A-7) gilt wieder Rechts vor Links.',
        uk: '• На **зламі головної дороги (T-6a)** обов’язково вмикай поворотник при зміні напрямку!\n• Між двома авто на другорядній (A-7) діє правило правої руки.',
      ),
      practicalCarTip: (
        pl: 'Na skrzyżowaniu bez znaków (szczególnie na osiedlach) zdejmij nogę z gazu dużo wcześniej i rzuć okiem w prawą uliczkę — jeśli jedzie stamtąd auto lub rower, zatrzymaj się przed linią skrzyżowania. Na łamanym pierwszeństwie T-6a włącz kierunkowskaz zawsze wtedy, gdy skręcasz kierownicą!',
        en: 'At unmarked residential intersections, lift off the throttle early and scan the right street first; on T-6a broken priority, always signal whenever you turn the steering wheel.',
        de: 'An unbeschilderten Kreuzungen früh Gas wegnehmen und nach rechts schauen; bei T-6a beim Abbiegen immer blinken.',
        uk: 'На нерегульованих перехрестях без знаків завчасно зменш швидкість і перевір дорогу справа; на T-6a завжди вмикай поворотник при зміні напрямку.',
      ),
    ),
    WordRuleTopic(
      id: 'merging',
      categoryKeywords: ['włączanie się do ruchu'],
      contentKeywords: [
        'włącz',
        'posesj',
        'gruntow',
        'zatok',
        'autobus',
        'd-40',
        'stref',
        'pobocz',
        'parkingu',
      ],
      citedLaw: 'Art. 17 oraz Art. 18 PRD',
      relatedSignCodes: ['D-40', 'D-41', 'D-15'],
      simpleExplanation: (
        pl: 'Gdy ruszasz z pobocza/parkingu albo wyjeżdżasz z posesji, drogi gruntowej, drogi wewnętrznej lub **strefy zamieszkania (D-40/D-41)** — **włączasz się do ruchu**. Zasada prawej ręki wtedy NIE DZIAŁA: musisz ustąpić pierwszeństwa **każdemu** pojazdowi i pieszemu!',
        en: 'Starting from a curb/parking spot, or exiting a driveway, dirt road, internal road, or **residential zone (D-40)** counts as **merging into traffic**. The right-hand rule does NOT apply — yield to everyone!',
        de: 'Beim Anfahren vom Fahrbahnrand oder Verlassen von Grundstück, Feldweg oder **Wohnbereich (D-40)** gilt **Einfahren in den Verkehr** — du musst **allen** Vorfahrt gewähren!',
        uk: 'Виїзд із двору, ґрунтової дороги, паркінгу чи **житлової зони (D-40)** — це **початок руху / в’їзд у потік**. Правило правої руки НЕ діє — ти зобов’язаний пропустити **усіх**!',
      ),
      legalDetails: (
        pl: '• **Art. 17 ust. 1 PRD**: Definiuje włączanie się do ruchu (posesja, obiekt przydrożny, droga gruntowa, wewnętrzna, strefa zamieszkania, ruszenie po postoju).\n• **Art. 18 ust. 1 PRD**: W obszarze zabudowanym masz obowiązek umożliwić autobusowi/trolejbusowi włączenie się z oznaczonego przystanku (jeśli sygnalizuje kierunkowskazem).',
        en: '• **Art. 17(1) PRD**: Lists every merging case (driveway, dirt/internal road, residential zone D-40, curb start).\n• **Art. 18 PRD**: In built-up areas, allow a signalling bus to leave a marked bus stop.',
        de: '• **Art. 17(1) PRD**: Einfahren aus Grundstück/Wohnzone.\n• **Art. 18 PRD**: Innerorts Linienbussen beim Ausfahren aus Haltestellen Platz machen.',
        uk: '• **Ст. 17(1) PRD**: Визначає виїзд у потік (двір, ґрунтова дорога, житлова зона D-40).\n• **Ст. 18 PRD**: У населеному пункті потрібно дати виїхати автобусу із зупинки.',
      ),
      examTraps: (
        pl: '• Najczęstsza pułapka 3-punktowa: kamera wyjeżdża ze **strefy zamieszkania (przekreślony znak D-41)**, a po prawej nie ma żadnego auta, za to z **lewej** nadjeżdża auto — MUSISZ mu ustąpić, bo włączasz się do ruchu!',
        en: '• Top 3-point trap: leaving a **residential zone (D-41)** and a car approaches from the **LEFT** — you MUST yield because you are merging!',
        de: '• Häufige 3-Punkt-Falle: Ausfahrt aus **Wohnzone (D-41)** — auch ein Fahrzeug von **LINKS** hat Vorfahrt!',
        uk: '• Часта пастка на 3 бали: виїзд із **житлової зони (D-41)** — авто **ЗЛІВА** має перевагу, бо ти лише в’їжджаєш на дорогу!',
      ),
      practicalCarTip: (
        pl: 'Wyjeżdżając z parkingu, bramy lub za znakiem D-41 (koniec strefy zamieszkania), włącz kierunkowskaz, zatrzymaj się przed chodnikiem/jezdnią, upewnij się co do pieszych i aut z OBU stron, i dopiero płynnie włącz się do ruchu.',
        en: 'When exiting a parking lot, driveway, or D-41 zone, signal, pause before the sidewalk/roadway, check BOTH directions for pedestrians and vehicles, then merge smoothly.',
        de: 'Bei Ausfahrt aus Parkplatz oder D-41 blinken, vor Gehweg/Fahrbahn prüfen und allen Vorfahrt gewähren.',
        uk: 'Виїжджаючи з парковки чи зони D-41, увімкни поворотник, перевір пішоходів та авто з ОБОХ боків і лише тоді виїжджай.',
      ),
    ),
    WordRuleTopic(
      id: 'pedestrians_cyclists',
      categoryKeywords: ['pieszych', 'rowerzystów'],
      contentKeywords: ['piesz', 'przejśc', 'rower', 'przejazd', 'hulajnog', 'uto', '1 m', 'wchodząc'],
      citedLaw: 'Art. 13, Art. 26 ust. 1–3, Art. 27 oraz Art. 33a–33d PRD',
      relatedSignCodes: ['D-6', 'D-6a', 'D-6b', 'P-10'],
      simpleExplanation: (
        pl: 'Pieszy **wchodzący na przejście** oraz znajdujący się na przejściu ma **pierwszeństwo**. Na przejściu i **bezpośrednio przed nim** obowiązuje bezwzględny zakaz wyprzedzania oraz omijania auta, które stanęło przed zebrą. Skręcając w drogę poprzeczną, ustępujesz też **rowerzyście i kierującemu hulajnogą elektryczną (max 20 km/h) jadącym prosto po przejeździe/ścieżce**.',
        en: 'Yield to pedestrians **stepping onto** or already on a crosswalk. Overtaking on or right before a crosswalk (and passing a vehicle stopped to yield) is strictly forbidden. When turning, yield to straight-going cyclists and e-scooter riders (max 20 km/h) on a cycle crossing.',
        de: 'Fußgänger **beim Betreten** des Zebrastreifens haben Vorrang! Überholen am/vor Zebrastreifen und Vorbeifahren an haltenden Autos ist streng verboten. Beim Abbiegen: Radfahrer und E-Scooter auf Radwegen durchlassen.',
        uk: 'Пішохід, який **вступає на перехід** або вже на ньому, має **перевагу**. Заборонено обгін на переході та перед ним і об’їзд авто, що зупинилося пропустити пішохода. При повороті пропускаєш велосипедиста та водія електросамоката на велопереїзді.',
      ),
      legalDetails: (
        pl: '• **Art. 26 ust. 1 PRD**: Pierwszeństwo pieszego wchodzącego na przejście (wyjątek: przed **tramwajem** pieszy ma pierwszeństwo dopiero będąc już na przejściu!).\n• **Art. 26 ust. 3**: Zakaz wyprzedzania na/przed przejściem (poza kierowanym sygnalizacją!).\n• **Art. 24 ust. 2 / Art. 27 / Art. 33a**: Min. **1,0 m** odstępu przy wyprzedzaniu roweru/hulajnogi; na zwykłym przejściu dla pieszych (bez D-6a/D-6b) rowerzysta i kierujący hulajnogą muszą zejść i przeprowadzić pojazd.',
        en: '• **Art. 26(1) PRD**: Yield to entering pedestrians (note: trams yield once pedestrian is ON the crossing).\n• **Art. 26(3)**: Overtaking ban at/before crosswalks (except signal-controlled).\n• **Art. 24/27/33a**: Keep at least **1.0 m** clearance from cyclists/e-scooters.',
        de: '• **Art. 26(1) PRD**: Vorrang beim Betreten des Übergangs.\n• **Art. 26(3)**: Überholverbot an Zebrastreifen (außer bei Ampelbetrieb).\n• **Art. 24/27**: Mind. **1,0 m** Seitenabstand zu Radfahrern/E-Scootern.',
        uk: '• **Ст. 26(1) PRD**: Перевага пішохода, що вступає на перехід.\n• **Ст. 26(3)**: Заборона обгону перед переходом (крім регульованих).\n• **Ст. 24/27/33a**: Мінімум **1,0 м** бокового інтервалу до велосипедиста/самоката.',
      ),
      examTraps: (
        pl: '• Wyjątek egzaminacyjny: na przejściu z **działającą sygnalizacją świetlną** wyprzedzanie innych pojazdów jest wyjątkowo dozwolone!\n• Podczas skręcania w drogę poprzeczną pieszy na jej przejściu ZAWSZE ma przed Tobą pierwszeństwo (nawet gdy nie ma wyznaczonych pasów, jeśli przechodzi na skrzyżowaniu!).',
        en: '• Exam exception: overtaking IS permitted at a crosswalk where **traffic lights actively control traffic**.\n• Watch for cyclists on an adjacent bike lane when turning right!',
        de: '• Prüfungsausnahme: Bei **aktiver Ampelanlage** entfällt das Überholverbot am Übergang!\n• Beim Rechtsabbiegen immer Schulterblick zum Radweg!',
        uk: '• Виняток на іспиті: на переході зі **світлофором, що працює**, обгін дозволений!\n• При повороті праворуч завжди перевіряй велодоріжку (мертву зону)!',
      ),
      practicalCarTip: (
        pl: 'Przed każdym przejściem dla pieszych zdejmij nogę z gazu i kontroluj oba chodniki — gdy auto na pasie obok zwalnia lub stoi, natychmiast hamuj, bo wyprzedzanie/omijanie przed przejściem to przerwany egzamin i 15 pkt karnych!',
        en: 'Lift off the throttle before every crosswalk and scan both sidewalks; if an adjacent lane car slows or stops, brake immediately — passing it fails the exam instantly.',
        de: 'Vor jedem Zebrastreifen Gas wegnehmen und Gehwege scannen; bremst das Nachbarauto, sofort ebenfalls anhalten.',
        uk: 'Перед кожним переходом знімай ногу з газу і контролюй обидва тротуари; якщо авто поруч гальмує — негайно зупиняйся.',
      ),
    ),
    WordRuleTopic(
      id: 'speed_distance',
      categoryKeywords: ['prędkość i hamowanie'],
      contentKeywords: ['prędkoś', 'km/h', 'odstęp', 'hamow', 'poślizg', 'kolumn'],
      citedLaw: 'Art. 19–21 oraz Art. 19 ust. 3a PRD',
      relatedSignCodes: ['B-33', 'B-43', 'D-40', 'D-42', 'D-43'],
      simpleExplanation: (
        pl: 'Polskie limity (kat. B): **20 km/h** strefa zamieszkania, **50 km/h** obszar zabudowany (całą dobę!), **90 km/h** poza jednojezdniowa, **100 km/h** dwujezdniowa (>=2 pasy) / S-jednojezdniowa, **120 km/h** S-dwujezdniowa, **140 km/h** autostrada. Na S i A bezpieczny odstęp w metrach to **połowa prędkości** (np. 120 km/h -> min. **60 m**).',
        en: 'Polish speed limits (cat. B): **20 km/h** residential zone, **50 km/h** built-up area (24/7), **90** single carriageway, **100** dual carriageway / single-carriageway expressway, **120** dual expressway, **140 km/h** motorway. Expressway/motorway min gap = **half speed in meters** (120 -> 60 m).',
        de: 'Polnische Limits (Kat. B): **20** Wohnzone, **50** innerorts (ganztags!), **90** außerorts einbahnig, **100** zweibahnig / einbahnige Schnellstraße, **120** zweibahnige S-Straße, **140 km/h** Autobahn. Abstand auf S/A = **halber Tacho in Metern**.',
        uk: 'Ліміти у Польщі (кат. B): **20 км/год** житлова зона, **50 км/год** у місті (цілодобово!), **90** звичайна дорога, **100** розділена або однопроїзна S, **120** двопроїзна S, **140 км/год** автомагістраль. Дистанція на S і A = **половина швидкості в метрах**.',
      ),
      legalDetails: (
        pl: '• **Art. 20 PRD**: Z przyczepą poza obszarem zabudowanym limit to **70 km/h** (drogi zwykłe) i **80 km/h** (dwujezdniowe/S/A).\n• **Art. 19 ust. 3a PRD**: Bezpieczny odstęp na ekspresówce i autostradzie = 0,5 × prędkość [m].\n• **Tunel >500 m**: min. **5 m** w korku, **50 m** (kat. B <=3,5t) lub **80 m** (ciężarówki/autobusy) poza miastem.',
        en: '• **Art. 20 PRD**: Towing a trailer outside built-up area lowers limit to **70 / 80 km/h**.\n• **Art. 19(3a)**: Safe distance = half of speed in meters.\n• **Tunnels (>500 m)**: min. **50 m** for cars (<=3.5t) or **80 m** for heavy vehicles.',
        de: '• **Art. 20 PRD**: Mit Anhänger außerorts max. **70 / 80 km/h**.\n• **Art. 19(3a)**: Abstand = halber Tacho in m.\n• **Tunnel (>500 m)**: mind. **50 m** Pkw / **80 m** Lkw.',
        uk: '• **Ст. 20 PRD**: З причепом поза містом ліміт **70 / 80 км/год**.\n• **Ст. 19(3a)**: Дистанція = половина швидкості в метрах.\n• **Тунель (>500 м)**: мін. **50 м** (до 3,5 т) або **80 м** (понад 3,5 т).',
      ),
      examTraps: (
        pl: '• **Pułapka 50 vs 60**: W Polsce **nie obowiązuje już limit 60 km/h w nocy** (23–5)! W obszarze zabudowanym ZAWSZE jest **50 km/h** (chyba że znak B-33/B-43 stanowi inaczej).\n• Droga dwujezdniowa poza miastem musi mieć co najmniej 2 pasy w każdym kierunku, aby limit wynosił 100 km/h (inaczej 90 km/h).\n• Między kolumnami ciężarówek odstęp to min. **500 m** (osobówek 200 m).',
        en: '• **Trap**: Poland abolished the 60 km/h night speed limit — built-up areas are **50 km/h 24/7**!\n• Gap between heavy-vehicle convoys is **500 m** (cars **200 m**).',
        de: '• **Falle**: Das alte Nachtlimit 60 km/h innerorts gibt es nicht mehr — es gelten **50 km/h rund um die Uhr**!\n• Abstand zwischen Lkw-Kolonnen: **500 m**.',
        uk: '• **Пастка**: Вночі в населеному пункті вже НЕ діє 60 км/год — цілодобово **50 км/год**!\n• Інтервал між колонами вантажівок — **500 м**.',
      ),
      practicalCarTip: (
        pl: 'Na egzaminie w mieście pilnuj prędkościomierza w okolicach 45–48 km/h przy limicie 50 km/h oraz 25–28 km/h w strefie „30”, a przy znaku D-42 pamiętaj, że każde skrzyżowanie odwołuje B-33, ale NIE odwołuje strefy B-43!',
        en: 'Keep 45–48 km/h in 50 km/h city zones and remember intersections cancel B-33 limits, NOT B-43 zone signs.',
        de: 'Innerorts ca. 45–48 km/h halten; Kreuzungen heben B-33 auf, aber nicht die Zone B-43.',
        uk: 'У місті тримай 45–48 км/год при ліміті 50; пам’ятай, що перехрестя скасовує B-33, але не зону B-43.',
      ),
    ),
    WordRuleTopic(
      id: 'maneuvers',
      categoryKeywords: ['manewry na drodze'],
      contentKeywords: ['wyprzedz', 'omija', 'wymija', 'cofa', 'zawraca', 'zmian', 'pas ruchu'],
      citedLaw: 'Art. 22–24 PRD',
      relatedSignCodes: ['B-21', 'B-23', 'B-25', 'D-3', 'P-2', 'P-4'],
      simpleExplanation: (
        pl: 'Przed każdym manewrem **upewnij się co do widoczności, ustąp mającym pierwszeństwo i zasygnalizuj manewr**. Pamiętaj: na drodze **jednokierunkowej (D-3)** i pod **B-21** (zakaz w lewo) nie wolno zawracać. Nie wyprzedzaj przed wierzchołkiem wzniesienia, na niebezpiecznym zakręcie ani na skrzyżowaniach (poza rondem i kierowanym).',
        en: 'Before every maneuver: check mirrors/blind spot, yield if required, signal clearly. Never U-turn on a **one-way road (D-3)** or at **B-21 (no left turn)**. Never overtake near a hill crest, blind warning bend, or uncontrolled intersection.',
        de: 'Vor jedem Manöver: Spiegel + Schulterblick + Blinken! Kein Wenden in **Einbahnstraßen (D-3)** oder bei **B-21**. Kein Überholen vor Kuppen, unübersichtlichen Kurven oder ungeregelten Kreuzungen.',
        uk: 'Перед кожним маневром: перевір видимість і дзеркала, дай дорогу і увімкни поворотник. Розворот заборонений на **односторонній (D-3)** і під знаком **B-21**. Не обганяй перед вершиною підйому, на небезпечних поворотах та перехрестях.',
      ),
      legalDetails: (
        pl: '• **Art. 24 PRD (Wyprzedzanie)**: Z prawej strony na obszarze zabudowanym min. 2 pasy w tym samym kierunku, poza obszarem min. 3 pasy (wyprzedzanie tramwaju zawsze z prawej, jeśli tory są na środku!).\n• **Art. 23 PRD (Cofanie)**: Zakazane w tunelu, na moście/wiadukcie, na ekspresówce i autostradzie.',
        en: '• **Art. 24 PRD**: Right-side overtaking is permitted with 2+ marked lanes inside built-up areas (3+ outside).\n• **Art. 23 PRD**: Reversing is banned in tunnels, on bridges/viaducts, motorways, and expressways.',
        de: '• **Art. 24 PRD**: Rechts überholen innerorts ab 2 markierten Fahrstreifen pro Richtung (außerorts ab 3).\n• **Art. 23 PRD**: Rückwärtsfahren in Tunneln, auf Brücken und Autobahnen verboten.',
        uk: '• **Ст. 24 PRD**: Обгін справа дозволений при 2+ смугах у місті та 3+ поза містом.\n• **Ст. 23 PRD**: Задній хід заборонено в тунелях, на мостах, швидкісних дорогах і автомагістралях.',
      ),
      examTraps: (
        pl: '• **B-21 vs B-23**: B-21 (zakaz skrętu w lewo) **zakazuje też zawracania**, ale B-23 (zakaz zawracania) **nie zabrania skrętu w lewo**!\n• **B-25 (zakaz wyprzedzania)**: dotyczy tylko wielośladowych silnikowych — **rower i jednośladowy motocykl** wolno wyprzedzić, o ile nie przekroczysz linii ciągłej P-4/P-2!',
        en: '• **B-21 vs B-23**: B-21 (no left turn) ALSO bans U-turns; B-23 (no U-turn) still allows a left turn!\n• **B-25** bans overtaking multi-track motor vehicles only — bicycles can still be passed safely if you do not cross solid lines.',
        de: '• **B-21 vs B-23**: B-21 verbietet auch das Wenden; B-23 erlaubt Linksabbiegen!\n• **B-25** erlaubt das Überholen von Fahrrädern/einspurigen Krädern ohne Überfahren von P-4.',
        uk: '• **B-21 vs B-23**: B-21 забороняє і розворот; B-23 дозволяє поворот ліворуч!\n• **B-25** забороняє обгін лише багатоколісних моторних ТЗ — велосипед можна обігнати без наїзду на суцільну лінію.',
      ),
      practicalCarTip: (
        pl: 'Przy każdej zmianie pasa i przed skrętem zastosuj żelazną sekwencję: lusterko wsteczne → lusterko boczne → kierunkowskaz → szybki rzut oka przez ramię (martwe pole) → płynny ruch kierownicą bez najeżdżania na linię ciągłą P-2/P-4.',
        en: 'Before every lane change or turn, run the sequence: center mirror → side mirror → indicator → shoulder check → smooth steering without touching solid lines.',
        de: 'Vor jedem Spurwechsel: Innenspiegel → Außenspiegel → Blinker → Schulterblick → flüssiges Lenken.',
        uk: 'Перед кожною зміною смуги: салонне дзеркало → бокове дзеркало → поворотник → погляд через плече → плавний маневр.',
      ),
    ),
    WordRuleTopic(
      id: 'stopping_parking',
      categoryKeywords: ['zatrzymanie i postój'],
      contentKeywords: ['postój', 'zatrzyman', 'b-35', 'b-36', 'chodnik', '10 m', '15 m', '1,5 m', 'p-7b'],
      citedLaw: 'Art. 46–49 oraz Art. 47 PRD',
      relatedSignCodes: ['B-35', 'B-36', 'P-7b', 'P-17', 'D-40'],
      simpleExplanation: (
        pl: 'Zapamiętaj 3 złote liczby parkowania: **10 m** od skrzyżowania, przejścia dla pieszych i przejazdu kolejowego; **15 m** od słupka przystanku; **1,5 m** wolnego chodnika dla pieszych (gdy auto ma DMC <= 2,5 t). Pod **B-36** nie stajesz nawet na 1 sekundę; pod **B-35** wolno stanąć do 1 minuty.',
        en: '3 golden parking distances: **10 m** from intersections, crosswalks, and rail crossings; **15 m** from transit stops; leave **1.5 m** clear sidewalk (cars <= 2.5 t). Under **B-36** no stopping even for 1 second; **B-35** allows up to 1 minute.',
        de: '3 goldene Maße: **10 m** vor Kreuzungen, Zebrastreifen, Bahnübergängen; **15 m** vor Haltestellen; **1,5 m** Gehwegbreite freilassen (Pkw <= 2,5 t). **B-36** = absolutes Haltverbot; **B-35** erlaubt Halten bis 1 Min.',
        uk: '3 головні числа паркування: **10 м** від перехресть, переходів та залізничних переїздів; **15 м** від зупинок; **1,5 м** вільного тротуару (ТЗ <= 2,5 т). Під **B-36** заборонена зупинка навіть на 1 секунду; **B-35** дозволяє до 1 хвилини.',
      ),
      legalDetails: (
        pl: '• **Art. 49 PRD**: Zakaz zatrzymania na przejazdach, skrzyżowaniach, w tunelach, na mostach, oraz **<10 m** przed przejściem (na drodze dwukierunkowej także <10 m **ZA** przejściem!).\n• **Art. 47 PRD**: Parkowanie na chodniku tylko pojazdami o DMC **<= 2,5 t** z zachowaniem **1,5 m** przejścia.',
        en: '• **Art. 49 PRD**: Ban within **10 m** before crosswalk/intersection (and 10 m after crosswalk on two-way roads!).\n• **Art. 47 PRD**: Sidewalk parking only for vehicles <= 2.5 t GVW leaving **1.5 m** free.',
        de: '• **Art. 49 PRD**: Verbot **<10 m** vor Kreuzung/Zebrastreifen (auf Gegenverkehrsstraßen auch dahinter!).\n• **Art. 47 PRD**: Gehwegparken nur bis 2,5 t zGG mit **1,5 m** Restbreite.',
        uk: '• **Ст. 49 PRD**: Заборонено **<10 м** перед переходом/перехрестям (на двосторонній дорозі також за переходом!).\n• **Ст. 47 PRD**: На тротуарі лише ТЗ до 2,5 т, залишаючи **1,5 м** пішоходам.',
      ),
      examTraps: (
        pl: '• **Zatrzymanie po lewej stronie**: dozwolone na drodze jednokierunkowej lub w obszarze zabudowanym na dwukierunkowej o **małym ruchu**.\n• **Pobocze + linia krawędziowa ciągła (P-7b)**: linia ciągła ZABRANIA wjazdu na pobocze i postoju na nim (odwrotnie niż przerywana P-7a)!',
        en: '• **Trap**: Continuous edge line **P-7b** prohibits pulling onto the shoulder to stop or park!',
        de: '• **Falle**: Durchgezogene Randlinie **P-7b** verbietet das Befahren und Halten auf dem Seitenstreifen!',
        uk: '• **Пастка**: Суцільна крайова лінія **P-7b** забороняє заїзд і зупинку на узбіччі!',
      ),
      practicalCarTip: (
        pl: 'Gdy egzaminator prosi o zatrzymanie w wyznaczonym miejscu, szybko sprawdź czy nie stoisz w strefie B-35/B-36, przed linią P-7b, bliżej niż 10 m od skrzyżowania/pasów lub 15 m od przystanku — i przy wysiadaniu z chodnika zostaw pieszym co najmniej 1,5 m!',
        en: 'When asked to pull over, check for B-35/B-36, P-7b solid edge lines, 10 m clearance from intersections/crosswalks, 15 m from transit stops, and 1.5 m clear sidewalk.',
        de: 'Beim Anhalten auf B-35/B-36, P-7b, 10 m Abstand zu Kreuzung/Zebrastreifen, 15 m zur Haltestelle und 1,5 m Gehweg achten.',
        uk: 'При зупинці перевір відсутність B-35/B-36, лінії P-7b, 10 м до перехрестя/переходу, 15 м до зупинки та 1,5 м на тротуарі.',
      ),
    ),
    WordRuleTopic(
      id: 'special_roads',
      categoryKeywords: ['drogach specjalnych', 'autostrad', 'strefy ruchu'],
      contentKeywords: ['autostrad', 'ekspresow', 'd-7', 'd-9', 'korytarz', 'tunel'],
      citedLaw: 'Art. 2 pkt 3–4, Art. 9 ust. 2–5, Art. 16 oraz Art. 45 PRD',
      relatedSignCodes: ['D-7', 'D-8', 'D-9', 'D-10', 'D-40', 'D-52'],
      simpleExplanation: (
        pl: 'Na **autostradach i drogach ekspresowych** obowiązuje zakaz zatrzymywania się (poza awarią), cofania, zawracania i holowania zwykłym autem. W razie zatoru MUSISZ natychmiast utworzyć **korytarz życia**: lewy pas zjeżdża w **LEWO**, wszystkie pozostałe pasy w **PRAWO**.',
        en: 'On **motorways and expressways**: stopping (except breakdown), reversing, U-turns, and private towing are banned. When traffic jams, form a **life corridor**: leftmost lane pulls **LEFT**, all others pull **RIGHT**.',
        de: 'Auf **Autobahnen und Schnellstraßen** sind Halten, Wenden, Rückwärtsfahren und privates Abschleppen verboten. Bei Stau **Rettungsgasse** bilden: ganz linker Streifen nach **LINKS**, alle anderen nach **RECHTS**.',
        uk: 'На **автомагістралях і швидкісних дорогах** заборонено зупинятися, здавати назад, розвертатися та буксирувати звичайним авто. У заторі формуй **коридор життя**: ліва смуга — **ЛІВОРУЧ**, решта — **ПРАВОРУЧ**.',
      ),
      legalDetails: (
        pl: '• **Art. 9 ust. 2 PRD**: Obowiązek utworzenia korytarza ratunkowego (korytarza życia).\n• **Art. 31 ust. 2 PRD**: Na autostradzie holować może wyłącznie pojazd przeznaczony do pomocy drogowej (do najbliższego wyjazdu/MOP).',
        en: '• **Art. 9(2) PRD**: Mandatory emergency corridor.\n• **Art. 31(2)**: Only specialized roadside-assistance trucks may tow on a motorway.',
        de: '• **Art. 9(2) PRD**: Pflicht zur Rettungsgasse.\n• **Art. 31(2)**: Abschleppen auf Autobahnen nur durch Pannendienst.',
        uk: '• **Ст. 9(2) PRD**: Обов’язковий коридор порятунку.\n• **Ст. 31(2)**: На автомагістралі буксирувати може лише спецтехніка дорожньої допомоги.',
      ),
      examTraps: (
        pl: '• Różnica na WORD: **droga ekspresowa** może być jednojezdniowa (100 km/h) lub dwujezdniowa (120 km/h), natomiast **autostrada** zawsze ma rozdzielone jezdnie i limit **140 km/h**.\n• Na autostradzie nie wolno wjeżdżać ciągnikami, rowerami ani motorowerami.',
        en: '• WORD difference: Expressways can be single (100 km/h) or dual (120 km/h) carriageway; motorways are always 140 km/h with divided carriageways.',
        de: '• Unterschied: Schnellstraßen können einbahnig (100 km/h) oder zweibahnig (120 km/h) sein; Autobahnen immer 140 km/h.',
        uk: '• Різниця: швидкісна дорога буває однопроїзна (100 км/год) або двопроїзна (120 км/год), автомагістраль — 140 км/год.',
      ),
      practicalCarTip: (
        pl: 'Wjeżdżając pasem rozbiegowym na ekspresówkę lub autostradę, przyspiesz dynamicznie do prędkości potoku (ok. 90–110 km/h), włącz lewy kierunkowskaz i płynnie włącz się w lukę — nigdy nie zatrzymuj się bez potrzeby na początku pasa rozbiegowego!',
        en: 'On an acceleration lane, match highway speed dynamically, signal left, and merge into a gap — avoid stopping unnecessarily on the ramp.',
        de: 'Auf dem Beschleunigungsstreifen zügig Tempo aufnehmen, links blinken und flüssig einfädeln.',
        uk: 'На смузі розгону динамічно набери швидкість потоку, увімкни лівий поворотник і плавно вливайся без зайвої зупинки.',
      ),
    ),
    WordRuleTopic(
      id: 'lights_horn',
      categoryKeywords: ['używanie świateł', 'sygnałów dźwiękowych'],
      contentKeywords: ['światł', 'mijania', 'drogow', 'dzienn', 'przeciwmgł', 'pozycyjn', 'klakson', 'dźwiękow', '50 m'],
      citedLaw: 'Art. 29, Art. 30 oraz Art. 51–52 PRD',
      simpleExplanation: (
        pl: 'W Polsce światła **mijania lub dzienne** obowiązują przez całą dobę, ale w **tunelu, nocy i w deszczu/mgle** ZAWSZE przełączasz na **mijania** (dzienne nie świecą z tyłu!). **Tylne światło przeciwmgłowe** włączasz dopiero, gdy widoczność spadnie **poniżej 50 m** — a po wyjściu z mgły natychmiast je wyłączasz.',
        en: 'Use **dipped or daytime lights** 24/7, but switch to **dipped headlights** at night, in tunnels, or rain/fog (DRLs often omit tail lights!). **Rear fog light** is ONLY allowed when visibility drops **below 50 m**.',
        de: 'Tagfahrlicht reicht nur bei guter Sicht am Tag! In **Tunneln, nachts oder bei Regen/Nebel** gilt **Abblendlicht**. Die **Nebelschlussleuchte** darf nur unter **50 m Sichtweite** brennen!',
        uk: 'Ближнє або денне світло обов’язкове цілодобово, але в **тунелі, вночі, у дощ чи туман** — лише **ближнє**! **Задні протитуманні ліхтарі** вмикаються тільки коли видимість падає **нижче 50 м**.',
      ),
      legalDetails: (
        pl: '• **Art. 51 PRD**: Jazda na samych **światłach pozycyjnych jest ZABRONIONA**. Światła drogowe (długie) wyłączasz na ~200–300 m przed autem z naprzeciwka lub w obszarze oświetlonym.\n• **Art. 29 PRD**: Zakaz używania **sygnału dźwiękowego** w obszarze zabudowanym (wyjątek: bezpośrednie niebezpieczeństwo).',
        en: '• **Art. 51 PRD**: Never drive on position/parking lights alone.\n• **Art. 29 PRD**: Horn is prohibited inside built-up areas unless avoiding immediate danger.',
        de: '• **Art. 51 PRD**: Fahren nur mit Standlicht ist verboten.\n• **Art. 29 PRD**: Hupen innerorts verboten, außer zur Abwendung unmittelbarer Gefahr.',
        uk: '• **Ст. 51 PRD**: Їзда на самих габаритних вогнях заборонена.\n• **Ст. 29 PRD**: Звуковий сигнал у місті заборонений (крім безпосередньої небезпеки).',
      ),
      examTraps: (
        pl: '• **Pułapka krętej drogi**: znak „kręta droga” + mgła = przednie przeciwmgłowe wolno włączyć także w nocy na bardzo krętych drogach oznakowanych znakami A-3/A-4 z tabliczką **T-5**.\n• Nigdy nie trąb, by pospieszyć kierowcę lub pieszego na pasach!',
        en: '• **Trap**: Front fog lights are also permitted at night on winding roads marked with A-3/A-4 + T-5 plate.\n• Never honk out of impatience!',
        de: '• **Falle**: Nebelscheinwerfer dürfen nachts auch auf kurvenreichen Straßen (A-3/A-4 + T-5) genutzt werden.\n• Nie aus Ungeduld hupen!',
        uk: '• **Пастка**: Передні протитуманні дозволені вночі на звивистих дорогах зі знаком A-3/A-4 + T-5.\n• Не сигналь нетерпляче!',
      ),
      practicalCarTip: (
        pl: 'Po ruszeniu z placu manewrowego w słoneczny dzień upewnij się, czy auto ma światła dzienne czy mijania (pokrętło na „mijania” to najbezpieczniejszy nawyk na egzaminie — wtedy świecą zawsze i z przodu, i z tyłu, także w tunelu i mżawce!).',
        en: 'Before leaving the yard, set headlights to dipped beam (not just auto/DRL) so both front and rear lights stay on in tunnels and light rain.',
        de: 'Auf dem Prüfungsplatz am besten direkt Abblendlicht einschalten — so bist du vorn und hinten immer sichtbar.',
        uk: 'Перед виїздом із майданчика вмикай ближнє світло — воно гарантує підсвітку спереду і ззаду навіть у тунелі чи дощ.',
      ),
    ),
    WordRuleTopic(
      id: 'railway',
      categoryKeywords: ['przejazd'],
      contentKeywords: ['kolej', 'rogatk', 'zapor', 'pociąg', 'słupek', 'tory', 'torow', 'g-1', 'g-3', 'g-4'],
      citedLaw: 'Art. 28 PRD oraz § 78 i § 98 Rozp. o znakach i sygnałach drogowych',
      relatedSignCodes: ['A-9', 'A-10', 'G-1a', 'G-1b', 'G-1c', 'G-3', 'G-4'],
      simpleExplanation: (
        pl: 'Przed przejazdem kolejowym zachowaj **szczególną ostrożność** i nie wjeżdżaj na tory, jeśli: świeci się czerwone światło (nawet gdy zapory już się podnoszą!), opadają rogatki, albo **po drugiej stronie brakuje miejsca** na zjazd.',
        en: 'Before a railway crossing, NEVER enter if the **red signal is flashing** (even while barriers are rising!), barriers are moving, or there is **no space to clear the tracks** on the other side.',
        de: 'Vor Bahnübergängen NIEMALS einfahren bei **Rotlicht** (auch wenn sich die Schranke hebt!), fallenden Schranken oder fehlendem Platz hinter den Gleisen.',
        uk: 'Перед залізничним переїздом НІКОЛИ не виїжджай на колії при **червоному світлі** (навіть коли шлагбаум підіймається!) або якщо за переїздом немає місця для з’їзду.',
      ),
      legalDetails: (
        pl: '• **Art. 28 ust. 3 PRD**: Zakaz objeżdżania opuszczonych półzapór i wyprzedzania na przejeździe oraz bezpośrednio przed nim.\n• **Słupki wskaźnikowe**: **G-1a** (3 kreski) = ~240–300 m, **G-1b** (2 kreski) = ~160–200 m, **G-1c** (1 kreska) = ~80–100 m.\n• **G-4** (podwójny krzyż św. Andrzeja) ostrzega o **dwóch lub więcej torach**!',
        en: '• **Art. 28(3) PRD**: Overtaking at or right before a rail crossing is banned.\n• **G-1a/b/c** markers (3/2/1 stripes) mark 300/200/100 m.\n• **G-4**: Multi-track crossing — watch for a second train!',
        de: '• **Art. 28(3) PRD**: Überholverbot am und unmittelbar vor Bahnübergängen.\n• **G-1a/b/c** Baken (3/2/1 Streifen) = 300/200/100 m.\n• **G-4**: Mehrgleisig — zweiten Zug prüfen!',
        uk: '• **Ст. 28(3) PRD**: Заборона обгону на переїзді та перед ним.\n• **G-1a/b/c** (3/2/1 смужки) = 300/200/100 м.\n• **G-4**: Багатоколійний переїзд — перевір сусідню колію!',
      ),
      examTraps: (
        pl: '• Gdy auto utknie między zaporami — w Polsce zapory są łamliwe: **wyłam rogatkę zderzakiem**, ratując życie, lub użyj numeru alarmowego z żółtej naklejki na napędzie rogatki (112 z ID przejazdu)!',
        en: '• If trapped between barriers: drive through/break the barrier arm rather than staying on the tracks, and call 112 with the yellow sticker crossing ID.',
        de: '• Wenn zwischen Schranken eingeschlossen: Schranke durchbrechen statt stehenzubleiben! 112 + gelben Aufkleber nutzen.',
        uk: '• Якщо застряг між шлагбаумами: проламай шлагбаум автом, щоб з’їхати з колій, або негайно телефонуй 112!',
      ),
      practicalCarTip: (
        pl: 'Przed przejazdem kolejowym (zwłaszcza bez zapór A-10) zwolnij tak, by móc bezpiecznie się zatrzymać, spójrz wyraźnie w lewo i w prawo (egzaminator obserwuje ruch głowy!), a gdy z naprzeciwka minie pociąg na G-4 — odczekaj chwilę, aż odsłoni się drugi tor!',
        en: 'Before any rail crossing, slow down enough to stop safely, visibly turn your head left and right (the examiner watches!), and on multi-track G-4 wait to verify the second track is clear.',
        de: 'Vor Bahnübergängen Tempo drosseln, sichtbar nach links und rechts schauen und bei G-4 das zweite Gleis prüfen.',
        uk: 'Перед переїздом зменш швидкість, демонстративно подивись ліворуч і праворуч, а на G-4 після проїзду поїзда перевір другу колію.',
      ),
    ),
    WordRuleTopic(
      id: 'towing_breakdown',
      categoryKeywords: ['holowanie i awarie'],
      contentKeywords: ['holow', 'trójkąt', 'link', 'sztywn', '30 km/h', '60 km/h', 'awaryjn', 'utknie'],
      citedLaw: 'Art. 31 oraz Art. 50 PRD',
      simpleExplanation: (
        pl: 'Limity prędkości wyłącznie podczas **holowania**: **30 km/h** w obszarze zabudowanym i **60 km/h** poza obszarem zabudowanym. W pojeździe holowanym siedzi kierowca z prawem jazdy, działa układ kierowniczy i hamulce (min. jeden na połączeniu sztywnym <=3 m, dwa na giętkim 4–6 m). W holowanym NIE włączasz świateł awaryjnych!',
        en: 'Towing-only speed limits: **30 km/h** built-up, **60 km/h** outside. The towed driver needs a valid licence and working brakes/steering. **Do NOT turn on hazard lights** on the towed car (use position/dipped lights + warning triangle on the left rear)!',
        de: 'Abschlepp-Tempolimits: **30 km/h** innerorts, **60 km/h** außerorts. Im gezogenen Pkw: gültiger Führerschein, Lenkung & Bremsen funktionsfähig. **Keine Warnblinkanlage** einschalten!',
        uk: 'Швидкість буксирування: **30 км/год** у місті, **60 км/год** поза ним. У буксированому авто має бути водій із правами та справні гальма/кермо. **НЕ вмикай аварійку** на буксированому авто (лише габарити/ближнє світло + знак аварійної зупинки зліва)!',
      ),
      legalDetails: (
        pl: '• **Art. 31 PRD**: Połączenie giętkie **4–6 m**, sztywne **max 3 m** (oznaczone na biało-czerwono lub żółtą/czerwoną chorągiewką).\n• **Art. 50 PRD (Trójkąt)**: W zabudowanym tuż za pojazdem/na nim; poza zabudowanym **30–50 m** za pojazdem; na autostradzie/ekspresówce **100 m** za pojazdem!',
        en: '• **Art. 31 PRD**: Flexible rope **4–6 m**, rigid bar **<= 3 m**.\n• **Art. 50 PRD (Triangle)**: right behind car in city, **30–50 m** outside city, **100 m** on motorway/expressway.',
        de: '• **Art. 31 PRD**: Seil **4–6 m**, Stange **<= 3 m**.\n• **Art. 50 PRD (Warndreieck)**: innerorts direkt dahinter, außerorts **30–50 m**, Autobahn **100 m**.',
        uk: '• **Ст. 31 PRD**: Гнучке зчеплення **4–6 м**, жорстке **<= 3 м**.\n• **Ст. 50 PRD (Трикутник)**: у місті одразу за авто, поза містом **30–50 м**, на S/A **100 м**.',
      ),
      examTraps: (
        pl: '• **Pułapka świateł awaryjnych**: w holowanym aucie włączamy światła **pozycyjne/mijania** (a w zespole w dzień także mijania z przodu), NIE światła awaryjne (bo znikają kierunkowskazy!).\n• Uwaga: 60 km/h dotyczy tylko holowania poza miastem (w mieście zwykła jazda to 50 km/h 24/7).',
        en: '• **Hazard-light trap**: Hazard lights mask turn signals, so they are **prohibited** on a towed vehicle during towing!',
        de: '• **Warnblinker-Falle**: Beim Abschleppen ist die Warnblinkanlage im gezogenen Fahrzeug verboten (verdeckt Blinker)!',
        uk: '• **Пастка аварійки**: Під час буксирування аварійна сигналізація заборонена, бо приховує поворотники!',
      ),
      practicalCarTip: (
        pl: 'W razie awarii na drodze najpierw włącz światła awaryjne, załóż kamizelkę odblaskową jeszcze przed wyjściem z auta na ruchliwej drodze, i ustaw trójkąt ostrzegawczy (w mieście za autem, poza miastem 30–50 m, na S/A 100 m).',
        en: 'On breakdown, switch on hazard lights, put on a reflective vest before stepping out near traffic, and place the warning triangle at the legal distance.',
        de: 'Bei Panne Warnblinker an, Warnweste noch im Auto anziehen und Warndreieck im richtigen Abstand aufstellen.',
        uk: 'При поломці увімкни аварійку, одягни жилет ще в салоні і постав трикутник на належній відстані.',
      ),
    ),
    WordRuleTopic(
      id: 'driver_state',
      categoryKeywords: ['stanu psychofizycznego'],
      contentKeywords: ['alkohol', 'promil', 'trzeźw', 'zmęcz', 'lek', 'koncentr', 'percepc', 'pole widzenia', 'czas reakcji'],
      citedLaw: 'Art. 45 ust. 1 pkt 1 PRD, Art. 87 KW oraz Art. 178a Kodeksu karnego',
      simpleExplanation: (
        pl: 'Dopuszczalny limit w Polsce to **poniżej 0,2 ‰**! Od **0,2 do 0,5 ‰** to stan po użyciu alkoholu (wykroczenie), a **powyżej 0,5 ‰** to stan nietrzeźwości (przestępstwo i do 3 lat więzienia + utrata prawa jazdy!). Zmęczenie i leki uspokajające wydłużają czas reakcji i zawężają pole widzenia.',
        en: 'Legal limit in Poland: **below 0.2‰**! **0.2–0.5‰** is a misdemeanor; **above 0.5‰** is a crime (prison + licence ban). Fatigue and sedatives widen reaction distance and cause tunnel vision.',
        de: 'Promillegrenze in Polen: **unter 0,2 ‰**! **0,2–0,5 ‰** = Ordnungswidrigkeit, **> 0,5 ‰** = Straftat. Müdigkeit und Medikamente verlängern die Reaktionszeit massiv.',
        uk: 'Допустима межа в Польщі: **менше 0,2 ‰**! **0,2–0,5 ‰** — адмінправопорушення, **> 0,5 ‰** — злочин! Втома та седативні ліки сильно уповільнюють реакцію та звужують поле зору.',
      ),
      legalDetails: (
        pl: '• **Art. 45 PRD**: Zakaz jazdy po alkoholu lub środku działającym podobnie do alkoholu.\n• **Fizyka reakcji**: Przy 90 km/h (25 m/s) w ciągu 1 sekundy czasu reakcji auto przejeżdża **25 metrów**, zanim stopa dotknie hamulca!',
        en: '• **Art. 45 PRD**: Strict ban under alcohol or similar substances.\n• **Reaction math**: At 90 km/h (25 m/s), 1 second of reaction equals **25 meters** before braking starts.',
        de: '• **Art. 45 PRD**: Alkoholverbot.\n• **Reaktionsweg**: Bei 90 km/h (25 m/s) legt das Auto 25 m zurück, bevor du bremst.',
        uk: '• **Ст. 45 PRD**: Заборона керування у стані сп’яніння.\n• **Фізика**: При 90 км/год (25 м/с) авто проїжджає **25 м**, поки ти тільки натискаєш гальмо.',
      ),
      examTraps: (
        pl: '• **Pułapka prędkości a pole widzenia**: im szybciej jedziesz, tym Twoje **pole widzenia jest WĘŻSZE** (widzenie tunelowe), a nie szersze!\n• W przypadku konfiskaty pojazdu w Polsce próg to **1,5 ‰** lub recydywa/wypadek >= 1,0 ‰.',
        en: '• **Trap**: Higher speed makes your **field of vision NARROWER** (tunnel vision), never wider!',
        de: '• **Falle**: Höhere Geschwindigkeit macht das **Sichtfeld ENGER** (Tunnelblick), niemals breiter!',
        uk: '• **Пастка**: Чим вища швидкість — тим **ВУЖЧЕ поле зору** (тунельний зір)!',
      ),
      practicalCarTip: (
        pl: 'Na egzaminie utrzymuj wzrok daleko przed maską (10–15 sekund do przodu) i regularnie przenoś go na lusterka co 5–8 sekund — dzięki temu nie wpadniesz w widzenie tunelowe w stresujących sytuacjach na skrzyżowaniach.',
        en: 'Keep your gaze 10–15 seconds ahead and scan mirrors every 5–8 seconds so exam stress never narrows your visual field.',
        de: 'Blick weit voraus (10–15 Sek.) und alle 5–8 Sek. in die Spiegel schauen, um Tunnelblick zu vermeiden.',
        uk: 'Тримай погляд далеко вперед (на 10–15 секунд) і перевіряй дзеркала кожні 5–8 секунд, щоб уникнути тунельного зору.',
      ),
    ),
    WordRuleTopic(
      id: 'first_aid',
      categoryKeywords: ['pierwsza pomoc', 'razie wypadku'],
      contentKeywords: ['rko', 'resuscyt', 'oddech', 'krwotok', 'kask', 'bocznej', 'poszkodow', 'wypad', '30', 'defibryl'],
      citedLaw: 'Art. 44 ust. 2 PRD oraz Art. 162 Kodeksu karnego',
      simpleExplanation: (
        pl: 'Zawsze najpierw **własne bezpieczeństwo** (kamizelka, trójkąt, wyłączenie stacyjki, 112). Gdy poszkodowany jest **nieprzytomny i ODDYCHA** -> pozycja **boczna ustalona** (na drugim boku obracasz co ~30 min). Gdy **NIE ODDYCHA** -> RKO: **30 uciśnięć** na środku mostka (głębokość 5–6 cm, tempo 100–120/min) i **2 wdechy**.',
        en: 'First secure the scene (vest, triangle, ignition off, 112). **Unconscious & breathing** -> recovery position (turn side every ~30 min). **Not breathing** -> CPR **30 compressions** (center of chest, 5–6 cm) to **2 breaths**.',
        de: 'Immer zuerst **Eigenschutz** (Weste, Dreieck, 112). **Bewusstlos mit Atmung** -> stabile Seitenlage. **Keine Atmung** -> Wiederbelebung **30× Herzdruckmassage : 2× Beatmung**.',
        uk: 'Спочатку **власна безпека** (жилет, трикутник, вимкнене запалення, 112). **Без свідомості, але ДИХАЄ** -> стабільне бокове положення. **НЕ ДИХАЄ** -> СЛР: **30 натискань** на центр грудини : **2 вдихи**.',
      ),
      legalDetails: (
        pl: '• **Art. 162 KK / Art. 44 PRD**: Obowiązek udzielenia pomocy ofiarom wypadku (nie wolno odjechać, nawet jeśli sprawca już pomaga!).\n• **Kask motocyklisty**: zdejmujemy TYLKO gdy nieprzytomny nie oddycha lub ma niedrożne drogi oddechowe (w miarę możliwości w 2 osoby stabilizując kręgosłup szyjny!).',
        en: '• **Art. 162 Criminal Code / Art. 44 PRD**: Legal duty to stay and assist any injured person.\n• **Helmet**: remove ONLY if unconscious victim is not breathing / needs airway clearance.',
        de: '• **Art. 162 StGB / Art. 44 PRD**: Hilfeleistungspflicht — Unfallort nicht verlassen!\n• **Helm**: Nur abnehmen bei Bewusstlosigkeit mit Atemstillstand.',
        uk: '• **Ст. 162 КК / Ст. 44 PRD**: Юридичний обов’язок надати допомогу.\n• **Шолом**: знімають ТІЛЬКИ якщо постраждалий без свідомості не дихає або потребує очищення дихальних шляхів.',
      ),
      examTraps: (
        pl: '• Nigdy nie usuwaj ciał obcych (szkła, metalu) wbitych w ranę — zabezpiecz je dookoła opatrunkiem!\n• Nie dawaj poszkodowanemu leków ani wody do picia.\n• Jeśli obawiasz się zakażenia przy oddechach ratowniczych — same **uciśnięcia klatki piersiowej** też ratują życie!',
        en: '• Never pull out embedded objects from a wound, and never give water or pills to trauma victims.\n• Compressions-only CPR is valid if rescue breaths aren’t feasible.',
        de: '• Niemals Fremdkörper aus Wunden ziehen und kein Wasser/Medikamente geben!',
        uk: '• Ніколи не витягуй сторонні предмети з рани і не давай воду чи ліки постраждалому!',
      ),
      practicalCarTip: (
        pl: 'W prawdziwej sytuacji na drodze pamiętaj: zatrzymaj auto bezpiecznie przed miejscem zdarzenia, włącz światła awaryjne, załóż kamizelkę, wyłącz zapłon w rozbitym pojeździe i zadzwoń na 112 (tryb głośnomówiący pozwala prowadzić RKO bez przerywania!).',
        en: 'In a real incident: park safely before the scene, turn on hazards, put on a vest, switch off the damaged car’s ignition, and call 112 on speakerphone so your hands stay free for CPR.',
        de: 'Im Ernstfall: sicher davor anhalten, Warnblinker + Warnweste, Zündung im Unfallwagen aus, 112 per Freisprecher rufen.',
        uk: 'У реальному ДТП: зупинись безпечно перед місцем аварії, увімкни аварійку, одягни жилет, вимкни запалення пошкодженого авто і телефонуй 112 на гучному зв’язку.',
      ),
    ),
    WordRuleTopic(
      id: 'equipment_documents',
      categoryKeywords: ['wyposażenie pojazdu', 'dokumenty', 'technika kierowania'],
      contentKeywords: [
        'gaśnic',
        'trójkąt',
        'bieżnik',
        '1,6',
        'badani',
        'fotelik',
        '150 cm',
        'pas',
        'olej',
        'płyn',
        'dmc',
        '3,5',
        'czterokołow',
        'kategoria',
      ],
      citedLaw: 'Art. 39, Art. 66, Art. 81 PRD oraz Rozp. ws. warunków technicznych pojazdów',
      simpleExplanation: (
        pl: 'W polskim aucie osobowym (kat. B do **3,5 t DMC**) obowiązkowo przewozisz **sprawną gaśnicę (min. 1 kg ABC)** i **trójkąt ostrzegawczy** (apteczka i kamizelka są silnie zalecane!). Minimalna głębokość bieżnika opony to **1,6 mm**, dzieci przewozimy w fotelikach do **150 cm** wzrostu, a badania techniczne nowego auta robimy w rytmie **3 - 2 - 1 lat**.',
        en: 'Mandatory equipment in Poland (cat. B up to **3.5 t**): **ABC fire extinguisher** & **warning triangle**. Min tyre tread depth: **1.6 mm**. Child seat required up to **150 cm**. Periodic inspections for new cars: **3 - 2 - 1 years**.',
        de: 'Pflichtausstattung in Polen (Kat. B bis **3,5 t**): **Feuerlöscher (ABC)** und **Warndreieck**. Profiltiefe mind. **1,6 mm**. Kindersitz bis **150 cm**. HU-Frist für Neuwagen: **3 - 2 - 1 Jahre**.',
        uk: 'Обов’язкове оснащення у Польщі (кат. B до **3,5 т**): **вогнегасник (ABC)** і **трикутник**. Мін. протектор шини: **1,6 мм**. Дитяче крісло до **150 см**. Техогляд нового авто: **3 - 2 - 1 роки**.',
      ),
      legalDetails: (
        pl: '• **Art. 39 PRD**: Obowiązek pasów i fotelika (wyjątek m.in. powyżej 135 cm na tylnej kanapie, gdy masa/wzrost uniemożliwiają fotelik).\n• **Kategorie**: AM -> motorower/czterokołowiec lekki; B1 -> czterokołowiec; B -> auta do 3,5 t DMC (z lekką przyczepą do 750 kg = 4,25 t!).',
        en: '• **Art. 39 PRD**: Seatbelts & child restraints.\n• **Categories**: AM (moped/light quadricycle), B1 (quadricycle), B (up to 3.5 t GVW + 750 kg light trailer).',
        de: '• **Art. 39 PRD**: Anschnallpflicht & Kindersitz.\n• **Klassen**: AM (Kleinkraftrad), B1 (Vierrad), B (bis 3,5 t + 750 kg Anhänger).',
        uk: '• **Ст. 39 PRD**: Ремені безпеки та дитячі крісла.\n• **Категорії**: AM (мопед/легкий квадроцикл), B1 (квадроцикл), B (до 3,5 т + причіп 750 кг).',
      ),
      examTraps: (
        pl: '• **Pułapka apteczki**: W Polsce apteczka w aucie prywatnym NIE jest obowiązkowa prawnie (obowiązuje m.in. w autobusach/taxi), ale za brak **gaśnicy** lub **trójkąta** grozi mandat!\n• Kategoria **B** uprawnia w Polsce również do jazdy motocyklem **do 125 cm³** po 3 latach posiadania kat. B!',
        en: '• **First-aid kit trap**: In Poland a first-aid kit is recommended (not mandatory in private cars), whereas a **fire extinguisher & warning triangle** ARE mandatory!\n• Holding cat. B for 3+ years allows 125cc motorcycles (max 11 kW) in Poland.',
        de: '• **Verbandskasten-Falle**: Verbandskasten ist privat in Polen empfohlen, aber **Feuerlöscher & Warndreieck** sind Pflicht!',
        uk: '• **Пастка аптечки**: У Польщі аптечка для приватного легковика рекомендована, тоді як **вогнегасник і трикутник** є обов’язковими!',
      ),
      practicalCarTip: (
        pl: 'Na początku egzaminu praktycznego na placu WORD (Zadanie 1) egzaminator losuje 1 z 5 płynów/elementów pod maską i 1 z 9 świateł — pamiętaj, aby wskazać wlew/miarkę palcem (np. bagnet oleju, zbiorniczek hamulcowy między MIN a MAX) i sprawdzić światła z obu stron auta!',
        en: 'During Task 1 on the WORD yard, point directly to the fluid reservoir/dipstick (between MIN and MAX) and walk around the car to verify both sides of the lights.',
        de: 'Bei Aufgabe 1 auf dem Prüfungsplatz Flüssigkeitsstand (MIN–MAX) direkt zeigen und alle Leuchten rund ums Auto prüfen.',
        uk: 'На Завданні 1 на майданчику WORD чітко показуй рівень рідин між MIN та MAX і перевіряй роботу ліхтарів з обох боків авто.',
      ),
    ),
    WordRuleTopic(
      id: 'penalty_points_recidivism',
      categoryKeywords: ['kary', 'punkty karne', 'mandat', 'recydywa'],
      contentKeywords: ['punktów karnych', 'punkty karne', 'mandat', 'recydyw', 'zatrzymanie prawa jazdy', '24 pkt', '20 pkt', '15 pkt'],
      citedLaw: 'Art. 98, Art. 135 PRD oraz Taryfikator mandatów i punktów karnych 2026',
      simpleExplanation: (
        pl: 'Zasady punktów karnych w Polsce (stan 2026): za pojedyncze wykroczenie można dostać maksymalnie **15 punktów karnych**, a punkty kasują się po **1 roku od dnia opłacenia grzywny** (nie od dnia wykroczenia!). Limit to **24 pkt** (lub **20 pkt** w 1. roku od wydania prawa jazdy). W warunkach **recydywy** (ponowne poważne wykroczenie w ciągu 2 lat) mandat wynosi **2× stawka bazowa**!',
        en: 'Polish penalty points (2026): max **15 points** per single offense; points expire **1 year after paying the fine** (not from the offense date!). Limit is **24 pts** (**20 pts** in your 1st year). **Recidivism** within 2 years doubles the fine (**2×**)!',
        de: 'Polnische Strafpunkte (2026): max. **15 Punkte** pro Verstoß; Verfall **1 Jahr nach Bezahlung** des Bußgeldes! Limit: **24 Pkt** (**20 Pkt** im 1. Jahr). **Wiederholung** innerhalb von 2 Jahren = **doppeltes Bußgeld (2×)**!',
        uk: 'Штрафні бали в Польщі (2026): макс. **15 балів** за одне порушення; бали списуються через **1 рік після оплати штрафу** (не від дати порушення!). Ліміт — **24 бали** (**20 балів** у 1-й рік). **Рецидив** протягом 2 років подвоює штраф (**2×**)!',
      ),
      legalDetails: (
        pl: '• **Art. 135 ust. 1 pkt 2 PRD**: Zatrzymanie prawa jazdy na **3 miesiące** za przekroczenie prędkości o **>50 km/h** w obszarze zabudowanym (oraz za przewóz zbyt wielu osób).\n• **15 pkt karnych** grozi m.in. za nieustąpienie pieszemu na przejściu, wyprzedzanie na przejściu lub ominięcie auta zatrzymanego przed zebrą.',
        en: '• **Art. 135 PRD**: 3-month licence suspension for exceeding speed by **>50 km/h** in a built-up area.\n• **15 points**: failing to yield to a pedestrian or overtaking at a crosswalk.',
        de: '• **Art. 135 PRD**: 3 Monate Fahrverbot bei **>50 km/h** zu schnell innerorts.\n• **15 Punkte**: Vorfahrtsverletzung am Zebrastreifen.',
        uk: '• **Ст. 135 PRD**: Позбавлення прав на 3 місяці за перевищення **>50 км/год** у місті.\n• **15 балів**: непропуск пішохода чи обгін на переході.',
      ),
      examTraps: (
        pl: '• **Pułapka daty kasowania punktów**: punkty karne nie znikają po roku od wystawienia mandatu, lecz po **1 roku od uiszczenia grzywny** (lub uprawomocnienia wyroku)!',
        en: '• **Trap**: The 1-year expiry clock starts when you **pay the fine**, not on the day you were stopped!',
        de: '• **Falle**: Die 1-Jahres-Frist beginnt erst mit der **Bezahlung des Bußgeldes**!',
        uk: '• **Пастка**: 1 рік рахується від дня **оплати штрафу**, а не від дати порушення!',
      ),
      practicalCarTip: (
        pl: 'W pierwszym roku po zdaniu egzaminu (limit 20 pkt) nawet dwa poważniejsze błędy na pasach lub przekroczenie prędkości mogą kosztować utratę uprawnień — dlatego nawyk zwalniania przed każdą zebrą i pilnowania limitu 50 km/h chroni Cię od pierwszego dnia.',
        en: 'In your first year (20-point cap), two serious errors can cost your licence — build the habit of slowing before crosswalks and respecting 50 km/h from day one.',
        de: 'Im 1. Jahr (20-Punkte-Limit) zählt jeder Fehler doppelt — halte innerorts konsequent 50 km/h und achte auf Zebrastreifen.',
        uk: 'У перший рік (ліміт 20 балів) достатньо двох серйозних порушень, щоб втратити права — тримай 50 км/год і гальмуй перед кожним переходом.',
      ),
    ),
    WordRuleTopic(
      id: 'roundabouts',
      categoryKeywords: ['rondo', 'ruch okrężny'],
      contentKeywords: ['rondo', 'okrężn', 'c-12', 'turbinow', 'zjazd z ronda'],
      citedLaw: '§ 36 Rozp. w sprawie znaków i sygnałów drogowych oraz Art. 22 i 25 PRD',
      relatedSignCodes: ['C-12', 'A-7'],
      simpleExplanation: (
        pl: 'Na **rondzie** (znak **C-12**) kierunek jazdy wyznaczony jest wokół wyspy. Jeśli przed wjazdem stoi **C-12 + A-7**, ustępujesz pojazdom jadącym po rondzie (i tramwajom). Jeśli stoi **sam C-12** (bez A-7!), obowiązuje zasada prawej ręki — ustępujesz wjeżdżającym z prawej! Zjeżdżając z ronda, ZAWSZE włączasz **prawy kierunkowskaz**.',
        en: 'At a **roundabout (C-12)**: with **C-12 + A-7**, yield to traffic already on the roundabout; with **C-12 alone**, yield to vehicles entering from your right! Always signal **right when exiting**.',
        de: 'Am **Kreisverkehr (C-12)**: bei **C-12 + A-7** hat der Kreis Vorfahrt; bei **C-12 allein** gilt Rechts-vor-Links! Beim Ausfahren immer **rechts blinken**.',
        uk: 'На **кільці (C-12)**: при **C-12 + A-7** пропускаєш тих, хто на колі; при **лише C-12** діє перешкода справа! При з’їзді з кільця ЗАВЖДИ вмикай **правий поворотник**.',
      ),
      legalDetails: (
        pl: '• **§ 36 ZSD**: Nakaz ruchu okrężnego wokół wyspy lub placu.\n• **Art. 22 ust. 5 PRD**: Obowiązek sygnalizowania zmiany kierunku jazdy — przy wjeździe na rondo nie zmieniasz kierunku (jedziesz w prawo wokół wyspy), ale **przy zjeździe z ronda** sygnalizujesz prawym kierunkowskazem.',
        en: '• **§ 36 ZSD**: Mandatory circular flow around the central island.\n• **Art. 22(5) PRD**: Signal right when exiting the roundabout.',
        de: '• **§ 36 ZSD**: Vorgeschriebene Fahrtrichtung im Kreis.\n• **Art. 22(5) PRD**: Beim Verlassen rechts blinken.',
        uk: '• **§ 36 ZSD**: Обов’язковий рух по колу.\n• **Ст. 22(5) PRD**: Правий поворотник при з’їзді з кільця.',
      ),
      examTraps: (
        pl: '• **Pułapka ronda turbinowego**: na rondzie z liniami ciągłymi między pasami musisz wybrać właściwy pas **PRZED wjazdem** na rondo — w środku nie wolno przecinać linii ciągłej!',
        en: '• **Turbo-roundabout trap**: pick your exit lane BEFORE entering; crossing solid lane dividers inside is forbidden!',
        de: '• **Turbowechsel-Falle**: Spur VOR der Einfahrt wählen — im Kreis keine durchgezogene Linie überfahren!',
        uk: '• **Пастка турбо-кільця**: обери смугу ДО в’їзду — усередині перетинати суцільну лінію заборонено!',
      ),
      practicalCarTip: (
        pl: 'Na egzaminie w mieście: wjeżdżając na małe rondo w prawo lub prosto trzymaj prawy pas; w lewo/zawracanie zajmij lewy (jeśli są 2 pasy), a mijając zjazd poprzedzający Twój — wrzuć **prawy kierunkowskaz** i spójrz w prawe lusterko oraz martwe pole przed zjazdem!',
        en: 'On city roundabouts, signal **right** right as you pass the exit before yours, and check your right mirror and blind spot before exiting.',
        de: 'Auf dem Stadt-Kreisverkehr direkt nach der Ausfahrt vor deiner Ausfahrt rechts blinken und Schulterblick machen.',
        uk: 'На міському кільці вмикай **правий поворотник** одразу після проїзду попереднього з’їзду та перевіряй праве дзеркало й сліпу зону.',
      ),
    ),
    WordRuleTopic(
      id: 'emergency_vehicles',
      categoryKeywords: ['uprzywilejowane', 'kolumny'],
      contentKeywords: ['uprzywilejowan', 'karetka', 'straż', 'błysk', 'syrena', 'pomarańczow', 'autobus szkolny', 'kolumn'],
      citedLaw: 'Art. 9, Art. 53 oraz Art. 57 PRD',
      simpleExplanation: (
        pl: 'Pojazd jest **uprzywilejowany** wyłącznie wtedy, gdy wysyła **jednocześnie** sygnały świetlne (**niebieskie**) i **dźwiękowe** (w kolumnie pierwszy i ostatni ma też czerwone). Masz obowiązek ułatwić mu przejazd (zjechać na bok, na S/A utworzyć korytarz życia). Pojazd z **żółtymi/pomarańczowymi** błyskami (np. służba drogowa) NIE jest uprzywilejowany!',
        en: 'A vehicle is an **emergency vehicle** ONLY when using **both blue flashing lights AND sirens simultaneously**. You must clear the way. Vehicles with **amber/yellow** beacons (road maintenance) are NOT emergency vehicles!',
        de: 'Ein Einsatzfahrzeug hat Sonderrechte NUR bei **gleichzeitigem Blaulicht UND Martinshorn**. Fahrzeuge mit **gelbem Blinklicht** sind keine Einsatzfahrzeuge!',
        uk: 'Транспорт є **спеціальним (з перевагою)** ТІЛЬКИ тоді, коли одночасно увімкнені **сині проблискові маячки ТА сирена**! Авто з **жовтим/помаранчевим** маячком (дорожні служби) не має такого статусу.',
      ),
      legalDetails: (
        pl: '• **Art. 53 PRD**: Warunki uprzywilejowania (niebieskie + dźwięk).\n• **Art. 9 PRD**: Obowiązek ułatwienia przejazdu pojazdowi uprzywilejowanemu.\n• **Art. 57a PRD**: Zakaz wyprzedzania autobusu szkolnego podczas wsiadania/wysiadania dzieci (gdy ma światła awaryjne/tablicę).',
        en: '• **Art. 53 PRD**: Both blue lights and siren required.\n• **Art. 9 PRD**: Duty to yield and clear path.\n• **Art. 57a PRD**: Stop for a school bus with hazards on.',
        de: '• **Art. 53 PRD**: Blaulicht + Horn nötig.\n• **Art. 9 PRD**: Platz machen.\n• **Art. 57a PRD**: Schulbus mit Warnblinker nicht überholen.',
        uk: '• **Ст. 53 PRD**: Сині маячки + сирена.\n• **Ст. 9 PRD**: Обов’язок дати дорогу.\n• **Ст. 57a PRD**: Заборона обгону шкільного автобуса під час посадки дітей.',
      ),
      examTraps: (
        pl: '• **Pułapka „samego koguta”**: radiowóz z włączonym **tylko niebieskim światłem** bez syreny (np. podczas patrolu) NIE korzysta z pełnych uprawnień pojazdu uprzywilejowanego na skrzyżowaniu!\n• Nie wolno wjeżdżać pomiędzy pojazdy jadące w zorganizowanej kolumnie.',
        en: '• **Trap**: A police car with **blue lights only (no siren)** does NOT override normal priority rules at intersections!',
        de: '• **Falle**: Blaulicht **ohne Horn** begründet kein volles Wegerecht an Kreuzungen!',
        uk: '• **Пастка**: Поліція лише з **синім маячком без сирени** не має переваги проїзду на червоне чи під знак!',
      ),
      practicalCarTip: (
        pl: 'Gdy usłyszysz syrenę na egzaminie, nie panikuj i nie wjeżdżaj na czerwonym w popłochu na środek skrzyżowania — najpierw zobacz w lusterkach, skąd jedzie karetka, zjedź bezpiecznie do prawej krawędzi lub na pas awaryjny i zatrzymaj się, aż przejedzie.',
        en: 'When you hear a siren during the exam, locate it in your mirrors first, then pull smoothly to the right edge or shoulder without blindly running a red light into cross traffic.',
        de: 'Bei Martinshorn erst im Spiegel orten, dann ruhig an den rechten Rand fahren und anhalten.',
        uk: 'Почувши сирену на іспиті, спершу визнач у дзеркалах напрямок, а потім спокійно притиснись до правого краю без паніки.',
      ),
    ),
    WordRuleTopic(
      id: 'loading_dimensions',
      categoryKeywords: ['ładunek', 'wymiary', 'masy'],
      contentKeywords: ['ładun', 'chorągiewk', 'wymiar', 'szerokość', 'wysokość', 'długość', 'przyczep', '4,0 m', '2,55 m'],
      citedLaw: 'Art. 61–62 PRD oraz Rozp. ws. warunków technicznych pojazdów',
      simpleExplanation: (
        pl: 'Podstawowe normy ładunku i wymiarów: szerokość pojazdu max **2,55 m** (chłodnia 2,60 m), wysokość max **4,0 m**, długość zespołu pojazdów (auto + przyczepa) max **18,75 m**. Ładunek nie może zasłaniać świateł ani tablic. Jeśli wystaje z tyłu **> 0,5 m** (max 2,0 m), oznaczasz go **czerwoną chorągiewką** (min. 50×50 cm) lub pasami biało-czerwonymi.',
        en: 'Vehicle & load limits: max width **2.55 m**, max height **4.0 m**, car+trailer length **18.75 m**. Rear overhang **> 0.5 m** (max 2.0 m) requires a **red flag** (50×50 cm) or red-white stripes.',
        de: 'Maße & Ladung: Breite max. **2,55 m**, Höhe max. **4,0 m**, Gespannlänge max. **18,75 m**. Überstand hinten **> 0,5 m** (max. 2,0 m) mit **roter Fahne** (50×50 cm) sichern.',
        uk: 'Габарити та вантаж: ширина макс. **2,55 м**, висота макс. **4,0 м**, автопоїзд макс. **18,75 м**. Якщо вантаж виступає ззаду **> 0,5 м** (макс. 2,0 м), позначається **червоним прапорцем** (50×50 см).',
      ),
      legalDetails: (
        pl: '• **Art. 61 ust. 6 PRD**: Z przodu ładunek może wystawać max **0,5 m** od przedniej płaszczyzny pojazdu (i max **1,5 m** od siedzenia kierowcy).\n• **Z boków**: łączna szerokość z ładunkiem max **2,55 m** (wyjątkowo przy pojeździe <=2,55 m max **3,0 m**, jeśli wystaje <=23 cm z każdej strony).',
        en: '• **Art. 61(6) PRD**: Front overhang max **0.5 m** from bumper (1.5 m from driver seat).',
        de: '• **Art. 61(6) PRD**: Überstand vorn max. **0,5 m** (1,5 m ab Fahrersitz).',
        uk: '• **Ст. 61(6) PRD**: Виступ спереду макс. **0,5 м** (і макс. 1,5 м від сидіння водія).',
      ),
      examTraps: (
        pl: '• **Pułapka w nocy / przy złej widoczności**: wtedy czerwona chorągiewka z tyłu nie wystarcza — ładunek wystający >0,5 m z tyłu musi mieć **czerwone światło i czerwone odblaski**!',
        en: '• **Night trap**: At night or in poor visibility, a red flag is NOT enough — rear overhang >0.5 m requires a **red light and red reflector**!',
        de: '• **Nacht-Falle**: Bei Dunkelheit reicht die rote Fahne nicht — es sind **rotes Licht + Rückstrahler** nötig!',
        uk: '• **Нічна пастка**: У темряві червоного прапорця замало — потрібні **червоний ліхтар і світловідбивач**!',
      ),
      practicalCarTip: (
        pl: 'Gdy ciągniesz nawet lekką przyczepę (do 750 kg) lub wieziesz rowery na haku, sprawdź przed ruszeniem światła stopu i kierunkowskazy na listwie oraz pamiętaj o szerszym braniu zakrętów i niższym limicie poza miastem (70/80 km/h)!',
        en: 'When towing a trailer or carrying a rear bike rack, verify brake/turn lights before moving, take wider corners, and obey the 70/80 km/h outside-city limits.',
        de: 'Mit Anhänger/Fahrradträger vor Abfahrt Beleuchtung prüfen, Kurven weiter nehmen und außerorts 70/80 km/h einhalten.',
        uk: 'З причепом чи велокріпленням перевір стопи й поворотники перед поїздкою, бери ширші повороти і тримай 70/80 км/год поза містом.',
      ),
    ),
    WordRuleTopic(
      id: 'safety_systems_ecodriving',
      categoryKeywords: ['systemy bezpieczeństwa', 'ekojazda', 'technika'],
      contentKeywords: ['abs', 'esp', 'asr', 'aquaplaning', 'poślizg', 'hamowanie silnikiem', 'ecodriving', 'podsterowność', 'nadsterowność'],
      citedLaw: 'Art. 3 i Art. 19 PRD (zasady bezpiecznego i ekonomicznego prowadzenia pojazdu)',
      simpleExplanation: (
        pl: 'System **ABS** zapobiega blokowaniu kół i pozwala **omijać przeszkodę podczas awaryjnego hamowania** (wciśnij hamulec i sprzęgło do oporu — nie puszczaj pedału, gdy drży!). **ESP/ESC** koryguje poślizg boczny. Podczas **aquaplaningu** (poduszka wodna) zdejmij nogę z gazu, wciśnij sprzęgło i **nie kręć gwałtownie kierownicą**.',
        en: '**ABS** prevents wheel lockup so you can **steer around obstacles** during emergency braking (press brake + clutch firmly even if the pedal vibrates!). **ESP** stabilizes skids. During **aquaplaning**, lift off throttle, press clutch, and hold the wheel steady.',
        de: '**ABS** verhindert Blockieren und erhält die **Lenkfähigkeit** (Bremse + Kupplung voll durchtreten!). **ESP** stabilisiert Schleudern. Bei **Aquaplaning**: Gas weg, Kupplung treten, ruhig lenken.',
        uk: '**ABS** запобігає блокуванню коліс і зберігає **керованість** при екстреному гальмуванні (тисни гальмо й зчеплення до упору!). **ESP** стабілізує занос. При **акваплануванні** відпусти газ, витисни зчеплення і не крути різко кермо.',
      ),
      legalDetails: (
        pl: '• **Ecodriving**: Hamowanie silnikiem (zdjęcie nogi z gazu na biegu przed światłami) daje **zerowe zużycie paliwa** w autach z wtryskiem oraz lepszą kontrolę nad autem na zjazdach w górach.',
        en: '• **Ecodriving**: Engine braking on descent/approach cuts fuel injection to zero and preserves brake pads.',
        de: '• **Ecodriving**: Motorbremse im Schubbetrieb senkt den Verbrauch auf null und schont die Bremsen.',
        uk: '• **Еководіння**: Гальмування двигуном знижує витрату пального до нуля і береже гальма на спусках.',
      ),
      examTraps: (
        pl: '• **Pułapka ABS**: ABS **NIE skraca zawsze drogi hamowania** (na luźnym śniegu, żwirze lub błocie droga z ABS może być wręcz dłuższa!) — jego główną rolą jest **zachowanie sterowności**.',
        en: '• **ABS trap**: ABS does NOT always shorten stopping distance (on loose snow/gravel it can be longer) — its main purpose is keeping **steering control**!',
        de: '• **ABS-Falle**: ABS verkürzt den Bremsweg auf Schnee/Schotter NICHT immer — es sichert vor allem die **Lenkbarkeit**!',
        uk: '• **Пастка ABS**: ABS НЕ завжди скорочує гальмівний шлях (на снігу чи гравії може бути довшим) — головна мета ABS зберегти **керованість**!',
      ),
      practicalCarTip: (
        pl: 'Na egzaminie praktycznym przy dojeździe do czerwonego światła z daleka zdejmuj nogę z gazu i redukuj biegi płynnie (hamowanie silnikiem) zamiast jechać na „luzie” — egzaminatorzy bardzo doceniają płynną, ekonomiczną technikę jazdy!',
        en: 'When approaching a distant red light on the exam, coast in gear (engine braking) instead of shifting to neutral — examiners reward smooth eco-driving.',
        de: 'Bei roter Ampel in der Ferne im Gang ausrollen (Motorbremse) statt im Leerlauf — Prüfer schätzen vorausschauendes Fahren.',
        uk: 'Під’їжджаючи здалеку до червоного світла на іспиті, гальмуй двигуном на передачі замість нейтралі — екзаменатори це високо цінують.',
      ),
    ),
  ];
}
