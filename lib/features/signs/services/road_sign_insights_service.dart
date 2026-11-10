import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Metadane jednej z 10 oficjalnych kategorii polskich znaków drogowych.
@immutable
class RoadSignCategoryMeta {
  final String id;
  final String titlePl;
  final String gridLabelKey;
  final int routeIndex;
  final String assetImagePath;
  final Color accentColor;

  const RoadSignCategoryMeta({
    required this.id,
    required this.titlePl,
    required this.gridLabelKey,
    required this.routeIndex,
    required this.assetImagePath,
    required this.accentColor,
  });
}

/// Centralna definicja 10 kategorii znaków używana spójnie przez wyszukiwarkę,
/// ekran główny, szczegóły znaku i quiz.
const List<RoadSignCategoryMeta> roadSignCategoriesMeta = <RoadSignCategoryMeta>[
  RoadSignCategoryMeta(
    id: 'mandatory',
    titlePl: 'Znaki nakazu',
    gridLabelKey: 'Znaki\nnakazu',
    routeIndex: 0,
    assetImagePath: 'assets/znakiNakazu.png',
    accentColor: Color(0xFF2563EB),
  ),
  RoadSignCategoryMeta(
    id: 'prohibition',
    titlePl: 'Znaki zakazu',
    gridLabelKey: 'Znaki\nzakazu',
    routeIndex: 1,
    assetImagePath: 'assets/znakiZakazu.png',
    accentColor: Color(0xFFDC2626),
  ),
  RoadSignCategoryMeta(
    id: 'horizontal',
    titlePl: 'Znaki poziome',
    gridLabelKey: 'Znaki\npoziome',
    routeIndex: 2,
    assetImagePath: 'assets/znaki_poziome.png',
    accentColor: Color(0xFF475569),
  ),
  RoadSignCategoryMeta(
    id: 'additional',
    titlePl: 'Znaki dodatkowe',
    gridLabelKey: 'Znaki\ndodatkowe',
    routeIndex: 3,
    assetImagePath: 'assets/znakiDodatkowe.png',
    accentColor: Color(0xFFB91C1C),
  ),
  RoadSignCategoryMeta(
    id: 'traffic_lights',
    titlePl: 'Sygnalizacja Świetlna',
    gridLabelKey: 'Sygnalizacja\nświetlna',
    routeIndex: 4,
    assetImagePath: 'assets/traffic-light.png',
    accentColor: Color(0xFF059669),
  ),
  RoadSignCategoryMeta(
    id: 'information',
    titlePl: 'Znaki informacyjne',
    gridLabelKey: 'Znaki\ninformacyjne',
    routeIndex: 5,
    assetImagePath: 'assets/znakInformacyjny.png',
    accentColor: Color(0xFF1D4ED8),
  ),
  RoadSignCategoryMeta(
    id: 'warning',
    titlePl: 'Znaki ostrzegawcze',
    gridLabelKey: 'Znaki\nostrzegawcze',
    routeIndex: 6,
    assetImagePath: 'assets/znakiOstrzegawcze.png',
    accentColor: Color(0xFFD97706),
  ),
  RoadSignCategoryMeta(
    id: 'complementary',
    titlePl: 'Znaki uzupełniające',
    gridLabelKey: 'Znaki\nuzupełniające',
    routeIndex: 7,
    assetImagePath: 'assets/znaki_uzupelniajace.png',
    accentColor: Color(0xFF2563EB),
  ),
  RoadSignCategoryMeta(
    id: 'plates',
    titlePl: 'Tabliczki do znaków',
    gridLabelKey: 'Tabliczki\ndo znaków',
    routeIndex: 8,
    assetImagePath: 'assets/tabliczki_do_znakow.jpg',
    accentColor: Color(0xFFB45309),
  ),
  RoadSignCategoryMeta(
    id: 'direction',
    titlePl: 'Znaki kierunkowe',
    gridLabelKey: 'Znaki\nkierunkowe',
    routeIndex: 9,
    assetImagePath: 'assets/znakiKierunkowe.png',
    accentColor: Color(0xFF0F766E),
  ),
];

/// Zwraca metadane kategorii po jej identyfikatorze (z bezpiecznym fallbackiem).
RoadSignCategoryMeta getCategoryMeta(String categoryId) {
  final normalized = categoryId.trim().toLowerCase();
  for (final meta in roadSignCategoriesMeta) {
    if (meta.id == normalized) return meta;
  }
  return roadSignCategoriesMeta.first;
}

/// Normalizuje polski tekst na potrzeby wyszukiwania (małe litery + bez znaków diakrytycznych).
String normalizeSignSearchText(String input) {
  final lower = input.toLowerCase();
  final buffer = StringBuffer();
  for (int i = 0; i < lower.length; i++) {
    switch (lower[i]) {
      case 'ą':
        buffer.write('a');
      case 'ć':
        buffer.write('c');
      case 'ę':
        buffer.write('e');
      case 'ł':
        buffer.write('l');
      case 'ń':
        buffer.write('n');
      case 'ó':
        buffer.write('o');
      case 'ś':
        buffer.write('s');
      case 'ź':
      case 'ż':
        buffer.write('z');
      default:
        buffer.write(lower[i]);
    }
  }
  return buffer.toString();
}

/// Normalizuje kod znaku (np. `b 36`, `b-36` -> `B36`).
String normalizeSignCode(String code) {
  return code
      .trim()
      .toUpperCase()
      .replaceAll('-', '')
      .replaceAll(' ', '')
      .replaceAll('.', '');
}

/// Przeszukuje kolekcję znaków po kodzie (`B-36`, `b36`, `A-7`, `D-1`) oraz po
/// nazwie i opisie (z tolerancją braku polskich znaków), sortując wg trafności.
List<RoadSignModel> searchRoadSigns(
  Iterable<RoadSignModel> signs, {
  required String query,
  required int languageIndex,
}) {
  final trimmed = query.trim();
  if (trimmed.isEmpty) {
    return List<RoadSignModel>.unmodifiable(signs);
  }

  final String normalizedQueryText = normalizeSignSearchText(trimmed);
  final String normalizedQueryCode = normalizeSignCode(trimmed);
  final List<String> tokens = normalizedQueryText
      .split(RegExp(r'\s+'))
      .where((token) => token.isNotEmpty)
      .toList(growable: false);

  final List<({RoadSignModel sign, int rank})> scored = [];

  for (final sign in signs) {
    final String signCodeRaw = sign.code.trim().toLowerCase();
    final String signCodeCompact = normalizeSignCode(sign.code);
    final String localizedName =
        normalizeSignSearchText(sign.getLocalizedName(languageIndex));
    final String plName = normalizeSignSearchText(sign.namePl);
    final String desc = normalizeSignSearchText(sign.descriptionPl);
    final String rule = normalizeSignSearchText(sign.legalRule);

    if (normalizedQueryCode.isNotEmpty) {
      if (signCodeRaw == normalizedQueryText ||
          signCodeCompact == normalizedQueryCode) {
        scored.add((sign: sign, rank: 0));
        continue;
      }
      if (signCodeRaw.startsWith(normalizedQueryText) ||
          signCodeCompact.startsWith(normalizedQueryCode)) {
        scored.add((sign: sign, rank: 1));
        continue;
      }
      if (signCodeCompact.contains(normalizedQueryCode)) {
        scored.add((sign: sign, rank: 2));
        continue;
      }
    }

    if (localizedName.startsWith(normalizedQueryText) ||
        plName.startsWith(normalizedQueryText)) {
      scored.add((sign: sign, rank: 3));
      continue;
    }

    final String nameHaystack = '$signCodeRaw $signCodeCompact $localizedName $plName';
    if (tokens.isNotEmpty &&
        tokens.every((token) => nameHaystack.contains(token))) {
      scored.add((sign: sign, rank: 4));
      continue;
    }

    final String fullHaystack = '$nameHaystack $desc $rule';
    if (tokens.isNotEmpty &&
        tokens.every((token) => fullHaystack.contains(token))) {
      scored.add((sign: sign, rank: 5));
    }
  }

  scored.sort((a, b) {
    final int rankCmp = a.rank.compareTo(b.rank);
    if (rankCmp != 0) return rankCmp;
    final int codeLenCmp = a.sign.code.length.compareTo(b.sign.code.length);
    if (codeLenCmp != 0) return codeLenCmp;
    return a.sign.code.compareTo(b.sign.code);
  });

  return List<RoadSignModel>.unmodifiable(scored.map((e) => e.sign));
}

/// Dopasowane pytanie egzaminacyjne z [QuestionRepository] powiązane z danym znakiem.
@immutable
class RelatedQuestionMatch {
  final QuestionModel question;
  final bool matchedInQuestion;
  final bool matchedInAnswers;
  final bool matchedInExplanation;
  final bool matchesPreferredLicense;

  const RelatedQuestionMatch({
    required this.question,
    required this.matchedInQuestion,
    required this.matchedInAnswers,
    required this.matchedInExplanation,
    required this.matchesPreferredLicense,
  });

  String get matchLocationLabel {
    if (matchedInQuestion && matchedInExplanation) {
      return T.t('W treści i wyjaśnieniu');
    }
    if (matchedInQuestion) return T.t('W treści pytania');
    if (matchedInExplanation) return T.t('W wyjaśnieniu WORD');
    return T.t('W odpowiedziach');
  }
}

/// Wyszukuje w bazie pytań wszystkie pozycje, w których treści, odpowiedziach lub
/// wyjaśnieniu pojawia się dokładnie kod znaku [signCode] (np. `B-36`, `A-7`, `D-1`).
List<RelatedQuestionMatch> findRelatedExamQuestions(
  Iterable<QuestionModel> questions, {
  required String signCode,
  String? preferredLicenseCode,
}) {
  final String trimmedCode = signCode.trim();
  if (trimmedCode.isEmpty) return const <RelatedQuestionMatch>[];

  // Kody dwuliterowe bez myślnika (`SB`, `ST`) dopasowujemy z zachowaniem wielkości liter,
  // aby uniknąć fałszywych trafień na zwykłych słowach.
  final bool hasHyphen = trimmedCode.contains('-');
  final RegExp codeRegex = RegExp(
    '(?<![A-Za-z0-9-])${RegExp.escape(trimmedCode)}(?![A-Za-z0-9-])',
    caseSensitive: !hasHyphen,
  );

  final String? normalizedPreferred =
      preferredLicenseCode?.trim().toUpperCase();
  final List<RelatedQuestionMatch> matches = <RelatedQuestionMatch>[];

  for (final q in questions) {
    final bool inQuestion = q.questionText.values.any(codeRegex.hasMatch);
    final bool inAnswers = q.answers.values.any(
      (list) => list.any(codeRegex.hasMatch),
    );
    final bool inExplanation = codeRegex.hasMatch(q.explanationPl);

    if (!inQuestion && !inAnswers && !inExplanation) {
      continue;
    }

    final bool matchesLicense = normalizedPreferred == null ||
        normalizedPreferred.isEmpty ||
        q.licenseCategories.any(
          (cat) => cat.trim().toUpperCase() == normalizedPreferred,
        );

    matches.add(
      RelatedQuestionMatch(
        question: q,
        matchedInQuestion: inQuestion,
        matchedInAnswers: inAnswers,
        matchedInExplanation: inExplanation,
        matchesPreferredLicense: matchesLicense,
      ),
    );
  }

  matches.sort((a, b) {
    if (a.matchesPreferredLicense != b.matchesPreferredLicense) {
      return a.matchesPreferredLicense ? -1 : 1;
    }
    final int aPrimary = (a.matchedInQuestion || a.matchedInExplanation) ? 0 : 1;
    final int bPrimary = (b.matchedInQuestion || b.matchedInExplanation) ? 0 : 1;
    if (aPrimary != bPrimary) return aPrimary.compareTo(bPrimary);

    final int pointsCmp = b.question.points.compareTo(a.question.points);
    if (pointsCmp != 0) return pointsCmp;

    return a.question.id.compareTo(b.question.id);
  });

  return List<RelatedQuestionMatch>.unmodifiable(matches);
}

/// Szczegółowe opracowanie pułapek i różnic egzaminacyjnych dla danego znaku na WORD.
@immutable
class RoadSignWordInsight {
  final String meaningSummary;
  final String wordExamRule;
  final String? trapHighlight;
  final List<String> contrastSignCodes;

  const RoadSignWordInsight({
    required this.meaningSummary,
    required this.wordExamRule,
    this.trapHighlight,
    this.contrastSignCodes = const <String>[],
  });
}

@immutable
class _WordTrapSpec {
  final String trapHighlight;
  final List<String> contrastSignCodes;

  const _WordTrapSpec({
    required this.trapHighlight,
    this.contrastSignCodes = const <String>[],
  });
}

const Map<String, _WordTrapSpec> _wordTrapCatalog = <String, _WordTrapSpec>{
  'B-35': _WordTrapSpec(
    trapHighlight:
        'Uwaga na różnicę z B-36: znak B-35 (zakaz postoju — jedna ukośna linia) '
        'zezwala na zatrzymanie pojazdu do 1 minuty (np. wysadzenie pasażera). '
        'Znak B-36 (dwie skrzyżowane linie) zabrania jakiegokolwiek zatrzymania '
        'nawet na 1 sekundę! Oba zakazy dotyczą również chodnika i pobocza.',
    contrastSignCodes: <String>['B-36', 'B-37', 'B-38'],
  ),
  'B-36': _WordTrapSpec(
    trapHighlight:
        'Uwaga na różnicę z B-35: znak B-36 (zakaz zatrzymywania się — niebieska '
        'tarcza ze skrzyżowanym czerwonym „X”) zabrania zatrzymania pojazdu nawet '
        'na 1 sekundę (chyba że wynika z ruchu lub przepisów). Znak B-35 pozwala '
        'na postój do 1 minuty. Zakaz B-36 obejmuje jezdnię, chodnik i pobocze '
        'po stronie znaku aż do skrzyżowania lub znaku odwołującego.',
    contrastSignCodes: <String>['B-35', 'D-40', 'P-17'],
  ),
  'B-21': _WordTrapSpec(
    trapHighlight:
        'Klasyczna pułapka WORD: znak B-21 „Zakaz skręcania w lewo” na najbliższym '
        'skrzyżowaniu ZABRANIA RÓWNIEŻ ZAWRACANIA! Jeśli chcesz zawrócić na '
        'skrzyżowaniu ze znakiem B-21, odpowiedź na egzaminie brzmi: NIE wolno.',
    contrastSignCodes: <String>['B-22', 'B-23', 'C-2'],
  ),
  'B-22': _WordTrapSpec(
    trapHighlight:
        'Zabrania skręcania w prawo tylko na najbliższym skrzyżowaniu (lub w '
        'najbliższy wjazd). W przeciwieństwie do B-21, nie dotyczy zawracania '
        'w lewo, o ile inne znaki nie zabraniają.',
    contrastSignCodes: <String>['B-21', 'B-23', 'C-4'],
  ),
  'B-23': _WordTrapSpec(
    trapHighlight:
        'Zabrania zawracania na odcinku drogi od znaku do najbliższego '
        'skrzyżowania włącznie, ale NIE zabrania samego skrętu w lewo! '
        'To odwrotna zależność niż przy znaku B-21.',
    contrastSignCodes: <String>['B-21', 'B-24', 'D-3'],
  ),
  'B-25': _WordTrapSpec(
    trapHighlight:
        'Pułapka na egzaminie: B-25 zabrania wyprzedzania pojazdów silnikowych '
        'wielośladowych. Jeśli na jezdni nie ma linii ciągłej (np. P-4), '
        'MOŻESZ wyprzedzić rower, motorower, pojazd zaprzęgowy oraz motocykl '
        'jednośladowy (bez wózka bocznego).',
    contrastSignCodes: <String>['B-26', 'B-27', 'P-4'],
  ),
  'B-26': _WordTrapSpec(
    trapHighlight:
        'Dotyczy wyłącznie samochodów ciężarowych o DMC powyżej 3,5 tony, '
        'ciągników samochodowych i pojazdów specjalnych — kierujący autem '
        'osobowym (kat. B) MOŻE wyprzedzać za tym znakiem.',
    contrastSignCodes: <String>['B-25', 'B-28', 'B-5'],
  ),
  'B-33': _WordTrapSpec(
    trapHighlight:
        'Pułapka z zakresem obowiązywania: limit B-33 obowiązuje do znaku B-34, '
        'B-42, kolejnego B-33, granicy obszaru zabudowanego (D-42/D-43) lub '
        'najbliższego skrzyżowania — CHYBA ŻE B-33 stoi na jednym słupku pod '
        'znakiem D-42 (wtedy dotyczy całego obszaru zabudowanego) lub z tabliczką T-20.',
    contrastSignCodes: <String>['B-34', 'B-43', 'D-42'],
  ),
  'B-43': _WordTrapSpec(
    trapHighlight:
        'Różnica wobec zwykłego B-33: w „Strefie ograniczonej prędkości” B-43 '
        'skrzyżowania NIE odwołują limitu! Ograniczenie obowiązuje w całej strefie '
        'aż do znaku B-44.',
    contrastSignCodes: <String>['B-44', 'B-33', 'D-40'],
  ),
  'B-1': _WordTrapSpec(
    trapHighlight:
        'B-1 („Zakaz ruchu w obu kierunkach”) dotyczy obu końców drogi, natomiast '
        'B-2 („Zakaz wjazdu”) zakazuje wjazdu wyłącznie od strony umieszczenia '
        'znaku (często stoi na wylocie ulicy jednokierunkowej).',
    contrastSignCodes: <String>['B-2', 'D-3', 'D-40'],
  ),
  'B-2': _WordTrapSpec(
    trapHighlight:
        'Oznacza ulicę jednokierunkową od strony pod prąd lub wjazd zamknięty '
        'z tego kierunku. Pamiętaj: w przeciwieństwie do B-1 nie zamyka ruchu '
        'pojazdów jadących z naprzeciwka.',
    contrastSignCodes: <String>['B-1', 'D-3'],
  ),
  'A-7': _WordTrapSpec(
    trapHighlight:
        'Różnica wobec B-20 (STOP): A-7 zobowiązuje do ustąpienia pierwszeństwa, '
        'lecz NIE wymaga bezwzględnego zatrzymania kół, jeśli droga z '
        'pierwszeństwem jest pusta i masz pełną widoczność. Przy linii P-13 '
        'zatrzymujesz się (gdy trzeba) przed trójkątami.',
    contrastSignCodes: <String>['B-20', 'D-1', 'P-13'],
  ),
  'B-20': _WordTrapSpec(
    trapHighlight:
        'Na WORD: przy znaku STOP musisz całkowicie unieruchomić koła ZAWSZE '
        '(nawet gdy skrzyżowanie jest całkowicie puste) — przed linią P-12, '
        'a w razie jej braku w miejscu zapewniającym widoczność drogi poprzecznej.',
    contrastSignCodes: <String>['A-7', 'P-12', 'D-1'],
  ),
  'D-1': _WordTrapSpec(
    trapHighlight:
        'Oznacza ciąg dróg z pierwszeństwem aż do znaku D-2. Gdy pod D-1 jest '
        'tabliczka T-6a/T-6b wskazująca łamane pierwszeństwo, przy zmianie '
        'kierunku jazdy po linii łamanej ZAWSZE włączasz kierunkowskaz!',
    contrastSignCodes: <String>['D-2', 'T-6a', 'A-7'],
  ),
  'D-3': _WordTrapSpec(
    trapHighlight:
        'Na drodze jednokierunkowej D-3 obowiązuje ZAKAZ zawracania! Przy skręcie '
        'w lewo masz obowiązek ustawić się przy lewej krawędzi jezdni (nie przy '
        'osi jezdni). Uwaga: na jezdni dwukierunkowej może być wyznaczony kontrapas '
        'rowerowy.',
    contrastSignCodes: <String>['B-2', 'C-5', 'B-23'],
  ),
  'D-40': _WordTrapSpec(
    trapHighlight:
        'W strefie zamieszkania: 1) maksymalnie 20 km/h, 2) pieszy ma pierwszeństwo '
        'na całej szerokości drogi (nie trzeba przejścia), 3) parkujesz TYLKO w '
        'miejscach wyznaczonych, 4) wyjeżdżając za D-41 WŁĄCZASZ SIĘ DO RUCHU '
        '(ustępujesz wszystkim, nie działa zasada prawej ręki)!',
    contrastSignCodes: <String>['D-41', 'D-42', 'B-43'],
  ),
  'D-42': _WordTrapSpec(
    trapHighlight:
        'Całą dobę obowiązuje limit 50 km/h (nie ma już wyższego limitu nocnego '
        '60 km/h!). Przy wyjeździe za D-43 poza obszarem zabudowanym na zwykłej '
        'drodze jednojezdniowej limit rośnie do 90 km/h.',
    contrastSignCodes: <String>['D-43', 'D-40', 'B-33'],
  ),
  'S-2': _WordTrapSpec(
    trapHighlight:
        'Jedno z najczęstszych pytań na WORD: przy zielonej strzałce warunkowej S-2 '
        'MUSISZ obowiązkowo zatrzymać pojazd przed sygnalizatorem (lub linią P-14), '
        'ustąpić pieszym i pojazdom na zielonym, i dopiero skręcić!',
    contrastSignCodes: <String>['S-1', 'S-3', 'P-14'],
  ),
  'S-3': _WordTrapSpec(
    trapHighlight:
        'W przeciwieństwie do zwykłego sygnalizatora S-1 i strzałki warunkowej S-2, '
        'sygnalizator kierunkowy S-3 zapewnia ruch BEZKOLIZYJNY (nie przecinasz '
        'toru pieszych ani innych pojazdów mających zielone światło), ale zakazuje '
        'zawracania, jeśli strzałka kierunkowa wskazuje tylko w lewo.',
    contrastSignCodes: <String>['S-2', 'S-1', 'B-21'],
  ),
  'P-4': _WordTrapSpec(
    trapHighlight:
        'Linii podwójnej ciągłej P-4 nie wolno ani przekraczać, ani najeżdżać na nią '
        'nawet jednym kołem. Wolno jednak wyprzedzać np. rowerzystę lub pojazd '
        'wolnobieżny, jeśli zmieścisz się z zachowaniem odstępu min. 1 m bez '
        'najechania na linię P-4.',
    contrastSignCodes: <String>['P-2', 'P-3', 'B-25'],
  ),
  'G-3': _WordTrapSpec(
    trapHighlight:
        'Krzyż św. Andrzeja G-3 oznacza przejazd kolejowy JEDNOTOROWY, a G-4 '
        '(podwójny krzyż) — WIELOTOROWY! Wyznacza miejsce bezwzględnego zatrzymania, '
        'gdy jedzie pociąg lub pali się czerwone światło na przejeździe.',
    contrastSignCodes: <String>['G-4', 'A-9', 'A-10'],
  ),
  'G-4': _WordTrapSpec(
    trapHighlight:
        'Podwójny krzyż św. Andrzeja (G-4) ostrzega przed przejazdem z co najmniej '
        'dwoma torami — po przejechaniu pierwszego pociągu ZAWSZE sprawdź, czy po '
        'sąsiednim torze nie nadjeżdża drugi!',
    contrastSignCodes: <String>['G-3', 'A-10', 'B-20'],
  ),
  'T-6a': _WordTrapSpec(
    trapHighlight:
        'Gruba linia wskazuje rzeczywisty przebieg drogi z pierwszeństwem (łamanym). '
        'Pamiętaj o kierunkowskazie, gdy zjeżdżasz z kursu na wprost (nawet jeśli '
        'pozostajesz na drodze z pierwszeństwem)!',
    contrastSignCodes: <String>['T-6c', 'D-1', 'A-7'],
  ),
};

/// Zwraca zwięzłe opracowanie egzaminacyjne WORD dla znaku [sign].
RoadSignWordInsight getWordInsightForSign(RoadSignModel sign) {
  final String upper = sign.code.trim().toUpperCase();
  final _WordTrapSpec? trap = _wordTrapCatalog[upper];

  final String summary = sign.descriptionPl.trim();
  final String rule = sign.legalRule.trim().isNotEmpty
      ? sign.legalRule.trim()
      : summary;

  return RoadSignWordInsight(
    meaningSummary: summary,
    wordExamRule: rule,
    trapHighlight: trap?.trapHighlight,
    contrastSignCodes: trap?.contrastSignCodes ?? const <String>[],
  );
}

/// Pojedyncze pytanie w szybkim quizie rozpoznawania znaków drogowych.
@immutable
class RoadSignQuizQuestion {
  final RoadSignModel targetSign;
  final List<RoadSignModel> options;
  final int correctIndex;

  const RoadSignQuizQuestion({
    required this.targetSign,
    required this.options,
    required this.correctIndex,
  });
}

const Set<String> _primaryQuizCategories = <String>{
  'warning',
  'prohibition',
  'mandatory',
  'information',
  'traffic_lights',
  'horizontal',
  'additional',
};

/// Generuje zestaw pytań do quizu rozpoznawania znaków drogowych na czas.
///
/// Każde pytanie zawiera dokładnie 4 niepowtarzalne opcje (preferencyjnie z tej samej
/// kategorii znaku, aby utrudnić zgadywanie na ślepo).
List<RoadSignQuizQuestion> generateRoadSignQuiz(
  List<RoadSignModel> allSigns, {
  int count = 10,
  String? categoryFilter,
  math.Random? random,
}) {
  if (allSigns.isEmpty || count <= 0) {
    return const <RoadSignQuizQuestion>[];
  }

  final math.Random rng = random ?? math.Random();
  final String? normalizedFilter =
      (categoryFilter == null || categoryFilter.trim().isEmpty)
          ? null
          : categoryFilter.trim().toLowerCase();

  List<RoadSignModel> candidates;
  if (normalizedFilter != null) {
    candidates = allSigns
        .where((s) => s.category.trim().toLowerCase() == normalizedFilter)
        .toList();
  } else {
    final List<RoadSignModel> primary = allSigns
        .where((s) => _primaryQuizCategories.contains(s.category.trim().toLowerCase()))
        .toList();
    candidates = primary.length >= count ? primary : List<RoadSignModel>.from(allSigns);
  }

  if (candidates.isEmpty) {
    return const <RoadSignQuizQuestion>[];
  }

  // Usuwamy duplikaty o identycznej nazwie w obrębie kandydatów, aby uniknąć niejednoznaczności.
  final Map<String, RoadSignModel> uniqueByName = <String, RoadSignModel>{};
  candidates.shuffle(rng);
  for (final sign in candidates) {
    final String nameKey = sign.namePl.trim().toLowerCase();
    uniqueByName.putIfAbsent(nameKey, () => sign);
  }

  final List<RoadSignModel> deck = uniqueByName.values.toList();
  deck.shuffle(rng);

  final int quizLength = math.min(count, deck.length);
  final List<RoadSignQuizQuestion> questions = <RoadSignQuizQuestion>[];

  for (int i = 0; i < quizLength; i++) {
    final RoadSignModel target = deck[i];
    final String targetNameKey = target.namePl.trim().toLowerCase();

    final List<RoadSignModel> sameCategory = allSigns
        .where(
          (s) =>
              s.code != target.code &&
              s.namePl.trim().toLowerCase() != targetNameKey &&
              s.category.trim().toLowerCase() ==
                  target.category.trim().toLowerCase(),
        )
        .toList()
      ..shuffle(rng);

    final List<RoadSignModel> otherCategories = allSigns
        .where(
          (s) =>
              s.code != target.code &&
              s.namePl.trim().toLowerCase() != targetNameKey &&
              s.category.trim().toLowerCase() !=
                  target.category.trim().toLowerCase(),
        )
        .toList()
      ..shuffle(rng);

    final List<RoadSignModel> distractors = <RoadSignModel>[];
    final Set<String> usedNames = <String>{targetNameKey};

    void addFrom(List<RoadSignModel> pool) {
      for (final s in pool) {
        if (distractors.length >= 3) break;
        final String key = s.namePl.trim().toLowerCase();
        if (usedNames.add(key)) {
          distractors.add(s);
        }
      }
    }

    addFrom(sameCategory);
    if (distractors.length < 3) {
      addFrom(otherCategories);
    }

    if (distractors.isEmpty) continue;

    final List<RoadSignModel> options = <RoadSignModel>[
      target,
      ...distractors,
    ]..shuffle(rng);

    final int correctIndex = options.indexWhere((s) => s.code == target.code);
    if (correctIndex < 0) continue;

    questions.add(
      RoadSignQuizQuestion(
        targetSign: target,
        options: List<RoadSignModel>.unmodifiable(options),
        correctIndex: correctIndex,
      ),
    );
  }

  return List<RoadSignQuizQuestion>.unmodifiable(questions);
}

