import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/localization/multilingual_question_explanation_service.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/spaced_repetition_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/shared/widgets/answer_buttons.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:nauka_jazdy/shared/widgets/explanation_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// 8 kuratorowanych kategorii pułapek egzaminacyjnych WORD.
enum WordTrapCategory {
  tramVsSignalsAndRoundabout,
  brokenPriorityD1A7T6,
  greenArrowS2Stop,
  prohibitionSignsB25B21B23B35B36,
  rightSideOvertaking,
  towingAndTrailerSpeeds,
  firstAidRkoHelmet,
  doubleImageVideoHiddenSignOrPedestrian;

  String get labelPl => switch (this) {
        WordTrapCategory.tramVsSignalsAndRoundabout =>
          'Tramwaj vs Sygnalizacja i Rondo',
        WordTrapCategory.brokenPriorityD1A7T6 =>
          'Łamane pierwszeństwo D-1/A-7 + T-6a/c (dwóch na głównej / dwóch na podporządkowanej)',
        WordTrapCategory.greenArrowS2Stop =>
          'Zielona strzałka S-2 (obowiązek zatrzymania przed sygnalizatorem!)',
        WordTrapCategory.prohibitionSignsB25B21B23B35B36 =>
          'Znaki zakazu B-25 (motocykl jednośladowy), B-21 vs B-23, B-35 vs B-36',
        WordTrapCategory.rightSideOvertaking =>
          'Wyprzedzanie z prawej strony (2 pasy vs 3 pasy poza miastem)',
        WordTrapCategory.towingAndTrailerSpeeds =>
          'Prędkości holowania (30 / 60 km/h) i pojazdu z przyczepą (70 / 80 km/h)',
        WordTrapCategory.firstAidRkoHelmet =>
          'Pierwsza pomoc RKO (30:2, dzieci 5 wdechów, zdejmowanie kasku)',
        WordTrapCategory.doubleImageVideoHiddenSignOrPedestrian =>
          'Podwójny obraz na wideo (zasłonięty znak lub pieszy wchodzący zza autobusu)',
      };

  String get shortLabelPl => switch (this) {
        WordTrapCategory.tramVsSignalsAndRoundabout => 'Tramwaj i Rondo',
        WordTrapCategory.brokenPriorityD1A7T6 => 'Łamane D-1/A-7 + T-6',
        WordTrapCategory.greenArrowS2Stop => 'Zielona strzałka S-2',
        WordTrapCategory.prohibitionSignsB25B21B23B35B36 =>
          'Zakazy B-25/21/23/35/36',
        WordTrapCategory.rightSideOvertaking => 'Wyprzedzanie z prawej',
        WordTrapCategory.towingAndTrailerSpeeds => 'Holowanie i przyczepa',
        WordTrapCategory.firstAidRkoHelmet => 'Pierwsza pomoc RKO',
        WordTrapCategory.doubleImageVideoHiddenSignOrPedestrian =>
          'Wideo: zasłonięty znak/pieszy',
      };
}

/// Kategoria podchwytliwej pułapki egzaminacyjnej WORD (kompatybilność filarów).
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
        ExamTrapType.highRiskOther => 'Wysokie ryzyko (3/2 pkt)',
      };

  String get shortLabelPl => switch (this) {
        ExamTrapType.tramAndBrokenPriority => 'Tramwaj i łamane',
        ExamTrapType.policeAndSignals => 'Policjant i światła',
        ExamTrapType.doubleNegationYesNo => 'Podwójne przeczenia',
        ExamTrapType.prohibitionWithPlate => 'Zakazy z tabliczką',
        ExamTrapType.highRiskOther => 'Inne pułapki',
      };
}

/// Pojedyncze pytanie zakwalifikowane do rankingu Top 100 Pułapek WORD.
@immutable
class ExamTrapEntry {
  final int rank;
  final QuestionModel question;
  final ExamTrapType trapType;
  final WordTrapCategory wordTrapCategory;
  final int riskScore;
  final String trapReason;

  const ExamTrapEntry({
    required this.rank,
    required this.question,
    required this.trapType,
    required this.wordTrapCategory,
    required this.riskScore,
    required this.trapReason,
  });
}

/// Automatycznie selekcjonuje do 100 najbardziej zdradliwych 3- i 2-punktowych
/// pytań dla danej kategorii prawa jazdy, gwarantując powiązanie każdej pułapki
/// z jedną z 8 kategorii `WordTrapCategory` oraz zbalansowaną reprezentację.
List<ExamTrapEntry> selectTop100ExamTraps(
  Iterable<QuestionModel> licenseQuestions, {
  int limit = 100,
}) {
  final List<_ScoredTrapCandidate> candidates = [];
  for (final q in licenseQuestions) {
    if (q.points != 3 && q.points != 2) continue;
    candidates.add(_scoreTrapCandidate(q));
  }

  candidates.sort((a, b) {
    final int scoreCompare = b.riskScore.compareTo(a.riskScore);
    if (scoreCompare != 0) return scoreCompare;
    final int ptsCompare = b.question.points.compareTo(a.question.points);
    if (ptsCompare != 0) return ptsCompare;
    return a.question.id.compareTo(b.question.id);
  });

  final Map<WordTrapCategory, List<_ScoredTrapCandidate>> categoryBuckets = {
    for (final cat in WordTrapCategory.values) cat: <_ScoredTrapCandidate>[],
  };
  final Map<ExamTrapType, List<_ScoredTrapCandidate>> pillarBuckets = {
    for (final type in ExamTrapType.values) type: <_ScoredTrapCandidate>[],
  };

  for (final c in candidates) {
    categoryBuckets[c.wordTrapCategory]!.add(c);
    pillarBuckets[c.trapType]!.add(c);
  }

  final int targetCount = math.min(limit, candidates.length);
  final List<_ScoredTrapCandidate> chosen = [];
  final Set<int> chosenIds = <int>{};

  // 1. Gwarantujemy reprezentację wszystkich 8 kategorii WordTrapCategory.
  final int perCategoryQuota = math.max(1, targetCount ~/ 12);
  for (final category in WordTrapCategory.values) {
    final list = categoryBuckets[category]!;
    for (int i = 0; i < list.length && i < perCategoryQuota; i++) {
      if (chosen.length >= targetCount) break;
      final item = list[i];
      if (chosenIds.add(item.question.id)) {
        chosen.add(item);
      }
    }
  }

  // 2. Dbamy o pokrycie 4 filarów ExamTrapType.
  final List<ExamTrapType> corePillars = <ExamTrapType>[
    ExamTrapType.tramAndBrokenPriority,
    ExamTrapType.policeAndSignals,
    ExamTrapType.doubleNegationYesNo,
    ExamTrapType.prohibitionWithPlate,
  ];
  final int perPillarQuota = math.max(1, targetCount ~/ 10);
  for (final pillar in corePillars) {
    final list = pillarBuckets[pillar]!;
    int alreadyInPillar = chosen.where((e) => e.trapType == pillar).length;
    for (int i = 0; i < list.length && alreadyInPillar < perPillarQuota; i++) {
      if (chosen.length >= targetCount) break;
      final item = list[i];
      if (chosenIds.add(item.question.id)) {
        chosen.add(item);
        alreadyInPillar++;
      }
    }
  }

  // 3. Uzupełniamy pozostałe miejsca najwyżej punktowanymi pułapkami (preferując 3 pkt).
  for (final item in candidates) {
    if (chosen.length >= targetCount) break;
    if (chosenIds.add(item.question.id)) {
      chosen.add(item);
    }
  }

  chosen.sort((a, b) {
    final int scoreCompare = b.riskScore.compareTo(a.riskScore);
    if (scoreCompare != 0) return scoreCompare;
    final int ptsCompare = b.question.points.compareTo(a.question.points);
    if (ptsCompare != 0) return ptsCompare;
    return a.question.id.compareTo(b.question.id);
  });

  return <ExamTrapEntry>[
    for (int i = 0; i < chosen.length; i++)
      ExamTrapEntry(
        rank: i + 1,
        question: chosen[i].question,
        trapType: chosen[i].trapType,
        wordTrapCategory: chosen[i].wordTrapCategory,
        riskScore: chosen[i].riskScore,
        trapReason: chosen[i].trapReason,
      ),
  ];
}

/// Zwraca 32 najtrudniejsze pułapki z listy Top 100 dla trybu
/// „Egzamin z Samych Pułapek”, z zachowaniem pokrycia 8 kategorii WORD.
List<ExamTrapEntry> selectHardest32ExamTraps(
  List<ExamTrapEntry> topTraps, {
  int count = 32,
}) {
  if (topTraps.length <= count) {
    return List<ExamTrapEntry>.unmodifiable(topTraps);
  }
  final List<ExamTrapEntry> selected = <ExamTrapEntry>[];
  final Set<int> selectedIds = <int>{};

  // Po 4 najtrudniejsze z każdej z 8 kategorii (8 * 4 = 32), a braki dopełniamy wg rankingu.
  for (final category in WordTrapCategory.values) {
    final matches = topTraps
        .where((e) => e.wordTrapCategory == category)
        .take(4);
    for (final entry in matches) {
      if (selected.length >= count) break;
      if (selectedIds.add(entry.question.id)) {
        selected.add(entry);
      }
    }
  }

  for (final entry in topTraps) {
    if (selected.length >= count) break;
    if (selectedIds.add(entry.question.id)) {
      selected.add(entry);
    }
  }

  selected.sort((a, b) => a.rank.compareTo(b.rank));
  return selected;
}

/// Liczy dokładnie opanowane pułapki (status `QuestionStatus.correct`) w ramach
/// zestawu Top 100 Pułapek WORD — wspólne źródło prawdy dla `ExamTrapsScreen`
/// i bramki „Przepustka do Auta” (`OskCourseRoadmapScreen`).
int countMasteredTop100Traps({
  required Iterable<QuestionModel> licenseQuestions,
  required Map<int, QuestionProgress> progressMap,
  int limit = 100,
}) {
  final List<ExamTrapEntry> topTraps =
      selectTop100ExamTraps(licenseQuestions, limit: limit);
  int mastered = 0;
  for (final entry in topTraps) {
    if (progressMap[entry.question.id]?.status == QuestionStatus.correct) {
      mastered++;
    }
  }
  return mastered;
}

class _ScoredTrapCandidate {
  final QuestionModel question;
  final ExamTrapType trapType;
  final WordTrapCategory wordTrapCategory;
  final int riskScore;
  final String trapReason;

  const _ScoredTrapCandidate({
    required this.question,
    required this.trapType,
    required this.wordTrapCategory,
    required this.riskScore,
    required this.trapReason,
  });
}

_ScoredTrapCandidate _scoreTrapCandidate(QuestionModel q) {
  final String qPl = (q.questionText['pl'] ?? '').toLowerCase();
  final String expPl = q.explanationPl.toLowerCase();
  final String catPl = q.thematicCategory.toLowerCase();
  final String combined = '$qPl $expPl $catPl';

  // --- Klasyfikacja do 8 kategorii WordTrapCategory ---
  int cat1Tram = 0;
  final bool hasTram =
      combined.contains('tramwaj') || combined.contains('szynow');
  if (hasTram) {
    cat1Tram += 40;
    if (combined.contains('sygnal') ||
        combined.contains('świetl') ||
        combined.contains('rondo') ||
        combined.contains('okręż') ||
        combined.contains('c-12') ||
        combined.contains('pętli') ||
        combined.contains('przystank') ||
        combined.contains('skrzyżow')) {
      cat1Tram += 50;
    }
  }

  int cat2Broken = 0;
  if (combined.contains('t-6') || combined.contains('łaman')) {
    cat2Broken += 92;
  } else if ((combined.contains('d-1') || combined.contains('a-7')) &&
      combined.contains('pierwszeństw')) {
    cat2Broken += 74;
  } else if (combined.contains('pierwszeństw') &&
      (combined.contains('podporządkowan') ||
          combined.contains('tabliczk') ||
          combined.contains('przebieg'))) {
    cat2Broken += 52;
  }

  int cat3GreenArrow = 0;
  if (combined.contains('s-2') ||
      (combined.contains('zielon') && combined.contains('strzałk')) ||
      (combined.contains('warunkow') &&
          (combined.contains('skręt') || combined.contains('sygnal')))) {
    cat3GreenArrow += 96;
  }

  int cat4Prohibitions = 0;
  if (combined.contains('b-25') ||
      combined.contains('b-26') ||
      combined.contains('b-21') ||
      combined.contains('b-22') ||
      combined.contains('b-23') ||
      combined.contains('b-35') ||
      combined.contains('b-36') ||
      combined.contains('jednoślad')) {
    cat4Prohibitions += 90;
  } else if (catPl.contains('zakazu') ||
      combined.contains('zakaz wyprzedzania') ||
      combined.contains('zakaz skręcania') ||
      combined.contains('zakaz zawracania') ||
      combined.contains('zakaz postoju') ||
      combined.contains('zakaz zatrzymywania') ||
      (combined.contains('zakaz') && combined.contains('nie dotyczy'))) {
    cat4Prohibitions += 64;
  }

  int cat5RightOvertake = 0;
  if (combined.contains('z prawej') ||
      (combined.contains('prawej strony') && combined.contains('wyprzedz'))) {
    cat5RightOvertake += 92;
  } else if (combined.contains('wyprzedz') &&
      (combined.contains('jezdni jednokierunkowej') ||
          (combined.contains('wyznaczon') && combined.contains('pas')))) {
    cat5RightOvertake += 76;
  }

  int cat6TowingTrailer = 0;
  if (combined.contains('holow')) {
    cat6TowingTrailer += 88;
    if (combined.contains('30') ||
        combined.contains('60') ||
        combined.contains('prędkoś')) {
      cat6TowingTrailer += 16;
    }
  } else if (combined.contains('przyczep') &&
      (combined.contains('prędkoś') ||
          combined.contains('km/h') ||
          combined.contains('dopuszczaln') ||
          combined.contains('70') ||
          combined.contains('80') ||
          combined.contains('autostrad') ||
          combined.contains('ekspresow'))) {
    cat6TowingTrailer += 88;
  }

  int cat7FirstAid = 0;
  final bool hasFirstAidContext = combined.contains('rko') ||
      combined.contains('resuscyt') ||
      combined.contains('uciśn') ||
      combined.contains('wdech') ||
      combined.contains('30:2') ||
      (combined.contains('pierwsz') && combined.contains('pomoc')) ||
      combined.contains('kask');
  if (hasFirstAidContext) {
    cat7FirstAid += 86;
    if (combined.contains('dzieck') ||
        combined.contains('niemowl') ||
        combined.contains('5 wdech') ||
        combined.contains('zdejm') ||
        combined.contains('zdjąć')) {
      cat7FirstAid += 14;
    }
  }

  int cat8Video = 0;
  if (q.mediaType == MediaType.video) {
    cat8Video += 46;
    if (combined.contains('zasłonięt') ||
        combined.contains('autobus') ||
        combined.contains('piesz') ||
        combined.contains('przejści') ||
        combined.contains('dziec') ||
        combined.contains('widocz') ||
        combined.contains('znak')) {
      cat8Video += 32;
    }
  }

  final List<({WordTrapCategory cat, int score})> catScores = [
    (cat: WordTrapCategory.tramVsSignalsAndRoundabout, score: cat1Tram),
    (cat: WordTrapCategory.brokenPriorityD1A7T6, score: cat2Broken),
    (cat: WordTrapCategory.greenArrowS2Stop, score: cat3GreenArrow),
    (
      cat: WordTrapCategory.prohibitionSignsB25B21B23B35B36,
      score: cat4Prohibitions
    ),
    (cat: WordTrapCategory.rightSideOvertaking, score: cat5RightOvertake),
    (cat: WordTrapCategory.towingAndTrailerSpeeds, score: cat6TowingTrailer),
    (cat: WordTrapCategory.firstAidRkoHelmet, score: cat7FirstAid),
    (
      cat: WordTrapCategory.doubleImageVideoHiddenSignOrPedestrian,
      score: cat8Video
    ),
  ]..sort((a, b) => b.score.compareTo(a.score));

  // Fallback dla pytań wysokiego ryzyka bez jednoznacznego słowa kluczowego:
  // wiążemy z najbardziej pokrewną z 8 kategorii WORD.
  WordTrapCategory chosenWordCategory = catScores.first.cat;
  if (catScores.first.score == 0) {
    if (catPl.contains('pierwszeństw')) {
      chosenWordCategory = WordTrapCategory.brokenPriorityD1A7T6;
    } else if (catPl.contains('zakaz') || catPl.contains('znak')) {
      chosenWordCategory = WordTrapCategory.prohibitionSignsB25B21B23B35B36;
    } else if (catPl.contains('wyprzedz')) {
      chosenWordCategory = WordTrapCategory.rightSideOvertaking;
    } else if (catPl.contains('prędkoś')) {
      chosenWordCategory = WordTrapCategory.towingAndTrailerSpeeds;
    } else if (catPl.contains('pomoc') || catPl.contains('wypadk')) {
      chosenWordCategory = WordTrapCategory.firstAidRkoHelmet;
    } else {
      chosenWordCategory =
          WordTrapCategory.doubleImageVideoHiddenSignOrPedestrian;
    }
  }

  // --- Klasyfikacja filarów ExamTrapType (kompatybilność wsteczna) ---
  int tramScore = cat1Tram + cat2Broken;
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
  if (cat3GreenArrow > 0) policeScore += 36;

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

  int plateScore = cat4Prohibitions;
  if (combined.contains('nie dotyczy')) plateScore += 36;
  if (combined.contains('tabliczk')) plateScore += 26;

  final List<({ExamTrapType type, int score})> rankedScores = [
    (type: ExamTrapType.tramAndBrokenPriority, score: tramScore),
    (type: ExamTrapType.policeAndSignals, score: policeScore),
    (type: ExamTrapType.doubleNegationYesNo, score: negationScore),
    (type: ExamTrapType.prohibitionWithPlate, score: plateScore),
  ]..sort((a, b) => b.score.compareTo(a.score));

  final best = rankedScores.first;
  final ExamTrapType chosenType =
      best.score >= 30 ? best.type : ExamTrapType.highRiskOther;

  int totalScore = math.max(catScores.first.score, best.score);
  if (q.points == 3) totalScore += 14;
  if (q.mediaType == MediaType.video) totalScore += 6;
  if (q.explanationPl.trim().isNotEmpty) totalScore += 4;
  if (totalScore < 20) {
    totalScore = 20 + (q.points == 3 ? 10 : 0);
  }

  return _ScoredTrapCandidate(
    question: q,
    trapType: chosenType,
    wordTrapCategory: chosenWordCategory,
    riskScore: totalScore,
    trapReason: _buildTrapReason(chosenWordCategory, chosenType, q),
  );
}

String _buildTrapReason(
  WordTrapCategory category,
  ExamTrapType type,
  QuestionModel q,
) {
  final String text = '${q.questionText['pl'] ?? ''} ${q.explanationPl}'
      .toLowerCase();

  return switch (category) {
    WordTrapCategory.tramVsSignalsAndRoundabout => T.t(
        'Pułapka tramwajowa: na rondzie (C-12) tramwaj zjeżdżający z wyspy ma pierwszeństwo przed samochodami opuszczającymi rondo, ale wjeżdżając na rondo bez sygnalizacji ustępuje pojazdom na rondzie (chyba że znaki mówią inaczej). Na skrzyżowaniu z sygnalizacją S-1/S-3 tramwaj podlega tym samym światłom co Ty — kierunkowskaz tramwaju nie zwalnia Cię z obserwacji sygnalizatora!',
      ),
    WordTrapCategory.brokenPriorityD1A7T6 => T.t(
        'Łamane pierwszeństwo (D-1/A-7 + T-6a/c): gruba linia wskazuje drogę główną. Dwóch kierujących na drodze głównej rozlicza się między sobą regułą prawej ręki lub skrętu w lewo, podobnie dwóch na podporządkowanej — nigdy nie zakładaj, że jazda na wprost automatycznie daje pierwszeństwo!',
      ),
    WordTrapCategory.greenArrowS2Stop => T.t(
        'Pułapka sygnalizatora S-2 (zielona strzałka): warunkowy skręt wymaga BEZWZGLĘDNEGO zatrzymania pojazdu przed sygnalizatorem (do zera!) oraz ustąpienia pierwszeństwa pieszym, rowerzystom i pojazdom jadącym z kierunku otwartego — samo zwolnienie oznacza oblany egzamin!',
      ),
    WordTrapCategory.prohibitionSignsB25B21B23B35B36 => text.contains('b-25')
        ? T.t(
            'Znak B-25 („Zakaz wyprzedzania”) zabrania wyprzedzania pojazdów silnikowych wielośladowych — wolno wyprzedzać motocykl jednośladowy (bez wózka bocznego), rower i motorower, o ile nie przekraczasz linii ciągłej ani innych zakazów.',
          )
        : text.contains('b-21') || text.contains('b-23')
            ? T.t(
                'Pułapka B-21 vs B-23: znak B-21 („Zakaz skręcania w lewo”) ZABRANIA także zawracania na tym skrzyżowaniu, natomiast B-23 („Zakaz zawracania”) pozwala skręcić w lewo!',
              )
            : T.t(
                'Pułapka B-35 vs B-36: znak B-35 („Zakaz postoju”) zezwala na unieruchomienie pojazdu do 1 minuty, natomiast B-36 („Zakaz zatrzymywania się”) zabrania nawet sekundowego zatrzymania (chyba że wynika z warunków ruchu). Zawsze sprawdź też tabliczkę pod znakiem!',
              ),
    WordTrapCategory.rightSideOvertaking => T.t(
        'Wyprzedzanie z prawej strony (art. 24 PoRD): na jezdni dwukierunkowej o co najmniej 2 pasach w tym samym kierunku wolno wyprzedzać z prawej WYŁĄCZNIE w obszarze zabudowanym; poza obszarem zabudowanym na jezdni dwukierunkowej potrzebne są minimum 3 wyznaczone pasy w jednym kierunku (na jednokierunkowej wystarczą 2 pasy).',
      ),
    WordTrapCategory.towingAndTrailerSpeeds => T.t(
        'Pułapka prędkości PoRD: podczas holowania obowiązuje limit 30 km/h w obszarze zabudowanym i 60 km/h poza nim (zakaz holowania na autostradzie). Dla samochodu osobowego z przyczepą limit to 70 km/h na zwykłej drodze jednojezdniowej oraz 80 km/h na drodze dwujezdniowej, ekspresowej i autostradzie!',
      ),
    WordTrapCategory.firstAidRkoHelmet => T.t(
        'Pierwsza pomoc (wytyczne ERC/WORD): RKO u dorosłego to 30 uciśnięć na 2 wdechy (100–120/min). U dziecka i niemowlęcia rozpoczynasz od 5 oddechów ratowniczych, a potem 30:2 (lub 15:2). Kask motocyklisty zdejmujesz TYLKO wtedy, gdy poszkodowany nie oddycha lub wymiotuje (zawsze w dwie osoby, stabilizując kręgosłup szyjny)!',
      ),
    WordTrapCategory.doubleImageVideoHiddenSignOrPedestrian => type ==
            ExamTrapType.doubleNegationYesNo
        ? T.tf(
            'Podwójna pułapka na wideo + przeczenie w pytaniu („zabrania się / nie wolno / mimo”): odpowiedź „{answer}” odnosi się do ZAKAZU w pytaniu, a w filmie zwróć uwagę na zasłonięty znak lub pieszego wchodzącego zza autobusu!',
            {'answer': T.t(q.correctAnswer)},
          )
        : T.t(
            'Pułapka podwójnej obserwacji na wideo WORD: na filmie pojawia się element maskujący zagrożenie (np. autobus zasłaniający pieszego przed przejściem, pojazd ograniczający widoczność lub znak ustawiony tuż przed skrzyżowaniem) — obserwuj oba brzegi kadru do samego końca nagrania!',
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
  WordTrapCategory? _selectedCategory;
  bool _onlyUnmastered = false;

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

  Future<void> _openHardest32Exam(
    List<ExamTrapEntry> topTraps,
    String licenseCode,
  ) async {
    final List<ExamTrapEntry> challengeEntries =
        selectHardest32ExamTraps(topTraps);
    if (challengeEntries.isEmpty) return;
    HapticService.mediumImpact();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ExamTrap32ChallengeScreen(
          entries: challengeEntries,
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

    final progressRepo = ProgressRepository.instance;
    final Map<int, QuestionProgress> progressMap =
        progressRepo.getProgressMapForLicense(licenseCode);

    bool isUnmastered(ExamTrapEntry e) =>
        progressMap[e.question.id]?.status != QuestionStatus.correct;

    final int unmasteredCount = topTraps.where(isUnmastered).length;

    final List<ExamTrapEntry> filtered = topTraps.where((e) {
      if (_selectedCategory != null && e.wordTrapCategory != _selectedCategory) {
        return false;
      }
      if (_onlyUnmastered && !isUnmastered(e)) {
        return false;
      }
      return true;
    }).toList(growable: false);

    final Map<WordTrapCategory, int> categoryCounts = {
      for (final cat in WordTrapCategory.values)
        cat: topTraps.where((e) => e.wordTrapCategory == cat).length,
    };

    int masteredCount = 0;
    for (final entry in topTraps) {
      if (progressMap[entry.question.id]?.status == QuestionStatus.correct) {
        masteredCount++;
      }
    }
    const int oskRequiredThreshold =
        OskStudentCourseProgress.requiredTopTrapsMastered;
    final bool oskGatePassed = masteredCount >= oskRequiredThreshold;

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
              T.tf('Kat. {code} • Pytania za 3 i 2 pkt', {'code': licenseCode}),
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
                                'Kuratorowany zestaw 100 najbardziej zdradliwych pytań za 3 i 2 pkt w 8 kategoriach WORD: tramwaj i rondo, łamane pierwszeństwo T-6, zielona strzałka S-2, zakazy B-25/B-21/B-35, wyprzedzanie z prawej, prędkości holowania/przyczepy, RKO oraz podwójny obraz wideo.',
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
                                  'Opanowane Pułapki: $masteredCount / ${topTraps.length}',
                                  key: const Key('exam_traps_mastered_counter'),
                                  style: AppTypography.labelLarge.copyWith(
                                    color: oskGatePassed
                                        ? colors.success
                                        : colors.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: oskGatePassed
                                        ? colors.successSurface
                                        : colors.warningSurface,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    oskGatePassed
                                        ? 'Przepustka do Auta: OK'
                                        : 'Próg OSK: $oskRequiredThreshold / 100',
                                    key: const Key('exam_traps_osk_gate_badge'),
                                    style: AppTypography.labelSmall.copyWith(
                                      color: oskGatePassed
                                          ? colors.success
                                          : colors.warning,
                                      fontWeight: FontWeight.w700,
                                    ),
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
                                  oskGatePassed
                                      ? colors.success
                                      : colors.warning,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(
                                  oskGatePassed
                                      ? Icons.verified_rounded
                                      : Icons.directions_car_filled_outlined,
                                  size: 16,
                                  color: oskGatePassed
                                      ? colors.success
                                      : colors.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    oskGatePassed
                                        ? 'Etap 2 bramki „Przepustka do Auta” zaliczony!'
                                        : 'Bramka „Przepustka do Auta”: opanuj jeszcze ${oskRequiredThreshold - masteredCount} pułapek.',
                                    style: AppTypography.labelSmall.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  key: const Key('exam_traps_open_osk_pass_btn'),
                                  onPressed: () {
                                    HapticService.lightImpact();
                                    GoRouter.maybeOf(context)
                                        ?.push('/osk/course');
                                  },
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    'Przepustka do Auta',
                                    style: AppTypography.labelSmall.copyWith(
                                      color: colors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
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
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              key: const Key('exam_traps_32_exam_button'),
                              onPressed: topTraps.isEmpty
                                  ? null
                                  : () => _openHardest32Exam(
                                        topTraps,
                                        licenseCode,
                                      ),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 48),
                                foregroundColor: colors.error,
                                backgroundColor:
                                    colors.errorSurface.withValues(alpha: 0.45),
                                side: BorderSide(
                                  color: colors.error.withValues(alpha: 0.45),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(
                                Icons.local_fire_department_rounded,
                              ),
                              label: Text(
                                '🔥 Egzamin z Samych Pułapek (32 najtrudniejsze pytania)',
                                textAlign: TextAlign.center,
                                style: AppTypography.labelLarge.copyWith(
                                  color: colors.error,
                                  fontWeight: FontWeight.w800,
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
                            key: const Key('trap_filter_all'),
                            label: '${T.t('Wszystkie')} (${topTraps.length})',
                            selected: _selectedCategory == null,
                            onTap: () =>
                                setState(() => _selectedCategory = null),
                          ),
                          _TrapFilterChip(
                            key: const Key('trap_filter_unmastered'),
                            label: T.tf(
                              'Nieopanowane ({count})',
                              {'count': unmasteredCount},
                            ),
                            selected: _onlyUnmastered,
                            onTap: () => setState(
                              () => _onlyUnmastered = !_onlyUnmastered,
                            ),
                          ),
                          for (final category in WordTrapCategory.values)
                            Tooltip(
                              message: category.labelPl,
                              child: _TrapFilterChip(
                                key: Key('trap_filter_${category.name}'),
                                label:
                                    '${category.shortLabelPl} (${categoryCounts[category] ?? 0})',
                                selected: _selectedCategory == category,
                                onTap: () => setState(
                                  () => _selectedCategory = category,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: filtered.isEmpty
                    ? SliverToBoxAdapter(
                        child: AppCard(
                          key: const Key('exam_traps_empty_filter_card'),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              Icon(
                                Icons.verified_rounded,
                                size: 36,
                                color: colors.success,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                T.t('Brak nieopanowanych pułapek w tym filtrze'),
                                textAlign: TextAlign.center,
                                style: AppTypography.titleSmall.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                T.t(
                                  'Wszystkie pułapki z wybranego zakresu masz już opanowane. Wyłącz filtr „Nieopanowane”, aby przejrzeć całość.',
                                ),
                                textAlign: TextAlign.center,
                                style: AppTypography.bodySmall.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : SliverList.separated(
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
                                          entry.wordTrapCategory.shortLabelPl,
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
                                          '#${entry.question.id} • ${T.tf('{points} pkt', {'points': entry.question.points})}',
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
  final int? points;

  const ExamTrapBadge({super.key, this.points});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final String label = points != null
        ? T.tf('⚠️ Pułapka WORD ({points} pkt)', {'points': points})
        : T.t('⚠️ Pułapka WORD (3 i 2 pkt)');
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
            label,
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
  late List<ExamTrapEntry> _sessionEntries;
  late int _currentIndex;
  bool _isSessionCompleted = false;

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
    _sessionEntries = List<ExamTrapEntry>.from(widget.entries);
    _currentIndex = _sessionEntries.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, _sessionEntries.length - 1);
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
      await SpacedRepetitionService.instance.recordAnswer(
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

  void _restartWithEntries(List<ExamTrapEntry> nextEntries) {
    if (nextEntries.isEmpty) return;
    setState(() {
      _sessionEntries = List<ExamTrapEntry>.from(nextEntries);
      _currentIndex = 0;
      _selectedAnswers.clear();
      _madeMistakes.clear();
      _isSessionCompleted = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 600.0);

    if (_isSessionCompleted) {
      int masteredInSession = 0;
      final List<ExamTrapEntry> toRepeatEntries = <ExamTrapEntry>[];
      for (final entry in _sessionEntries) {
        final int qId = entry.question.id;
        final bool answered = _selectedAnswers.containsKey(qId);
        final bool hadMistake = _madeMistakes.contains(qId);
        if (answered && !hadMistake) {
          masteredInSession++;
        } else {
          toRepeatEntries.add(entry);
        }
      }
      final int totalCount = _sessionEntries.length;
      final int repeatCount = toRepeatEntries.length;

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
          title: Text(
            T.t('Podsumowanie treningu pułapek'),
            style: AppTypography.titleLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: uiWidth,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  key: const Key('trap_solver_summary_card'),
                  padding: const EdgeInsets.all(20),
                  borderColor: repeatCount == 0
                      ? colors.success.withValues(alpha: 0.45)
                      : colors.warning.withValues(alpha: 0.45),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        repeatCount == 0
                            ? Icons.verified_rounded
                            : Icons.replay_circle_filled_rounded,
                        size: 40,
                        color: repeatCount == 0 ? colors.success : colors.warning,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        repeatCount == 0
                            ? T.t('Świetnie! Wszystkie pułapki opanowane')
                            : T.t('Sesja pułapek zakończona'),
                        textAlign: TextAlign.center,
                        style: AppTypography.titleLarge.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        T.tf(
                          'Opanowano bez błędu: {mastered} / {total} • Do powtórki: {repeat}',
                          {
                            'mastered': masteredInSession,
                            'total': totalCount,
                            'repeat': repeatCount,
                          },
                        ),
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMedium.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (toRepeatEntries.isNotEmpty) ...[
                        FilledButton.icon(
                          key: const Key('trap_solver_retry_mistakes_button'),
                          onPressed: () {
                            HapticService.mediumImpact();
                            _restartWithEntries(toRepeatEntries);
                          },
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(double.infinity, 48),
                            backgroundColor: colors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(
                            T.tf(
                              'Powtórz wymagające utrwalenia ({count})',
                              {'count': repeatCount},
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      OutlinedButton(
                        key: const Key('trap_solver_done_button'),
                        onPressed: () {
                          HapticService.lightImpact();
                          Navigator.of(context).pop();
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(T.t('Wróć do Top 100 Pułapek')),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final int total = _sessionEntries.length;
    final ExamTrapEntry currentEntry = _sessionEntries[_currentIndex];
    final QuestionModel current = currentEntry.question;
    final bool fav = _isFavorite(current);
    final bool hasAnswered = (_selectedAnswers[current.id] ?? 0) != 0;
    final bool isLast = _currentIndex >= total - 1;
    final Duration pageAnimDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 250);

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
          final entry = _sessionEntries[index];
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
                        points: q.points,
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
                                  duration: pageAnimDuration,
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
                              setState(() => _isSessionCompleted = true);
                            } else {
                              _pageController.nextPage(
                                duration: pageAnimDuration,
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
    super.key,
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

/// Tryb egzaminacyjny: „🔥 Egzamin z Samych Pułapek (32 najtrudniejsze pytania)”.
class ExamTrap32ChallengeScreen extends StatefulWidget {
  final List<ExamTrapEntry> entries;
  final String licenseCode;

  const ExamTrap32ChallengeScreen({
    super.key,
    required this.entries,
    required this.licenseCode,
  });

  @override
  State<ExamTrap32ChallengeScreen> createState() =>
      _ExamTrap32ChallengeScreenState();
}

class _ExamTrap32ChallengeScreenState extends State<ExamTrap32ChallengeScreen> {
  int _currentIndex = 0;
  final Map<int, int> _selectedAnswers = <int, int>{};
  bool _isFinished = false;

  String get _langCode => switch (T.aktualnyJezyk) {
        1 => 'en',
        2 => 'de',
        3 => 'uk',
        _ => 'pl',
      };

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

  Future<void> _selectAnswer(QuestionModel q, int choice) async {
    if (_isFinished) return;
    HapticService.selectionClick();
    setState(() {
      _selectedAnswers[q.id] = choice;
    });
  }

  Future<void> _confirmAndFinishExam() async {
    final int unansweredCount = widget.entries
        .where((e) => !_selectedAnswers.containsKey(e.question.id))
        .length;
    if (unansweredCount > 0) {
      final bool? confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) {
          final colors = dialogContext.appColors;
          return AlertDialog(
            key: const Key('trap_32_confirm_finish_dialog'),
            title: Text(T.t('Zakończyć test przed czasem?')),
            content: Text(
              T.tf(
                'Masz {unanswered} z {total} nieodpowiedzianych pytań. Brakujące odpowiedzi zostaną policzone jako błędne.',
                {'unanswered': unansweredCount, 'total': widget.entries.length},
              ),
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            actions: [
              TextButton(
                key: const Key('trap_32_confirm_cancel_btn'),
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(T.t('Wróć do pytań')),
              ),
              FilledButton(
                key: const Key('trap_32_confirm_finish_btn'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  foregroundColor: Colors.white,
                ),
                child: Text(T.t('Zakończ i oceń')),
              ),
            ],
          );
        },
      );
      if (confirmed != true || !mounted) return;
    }
    await _finishExam();
  }

  Future<void> _finishExam() async {
    HapticService.mediumImpact();
    for (final entry in widget.entries) {
      final int? selected = _selectedAnswers[entry.question.id];
      if (selected != null) {
        final bool correct = _isSelectionCorrect(selected, entry.question);
        await SpacedRepetitionService.instance.recordAnswer(
          licenseCode: widget.licenseCode,
          questionId: entry.question.id,
          isCorrect: correct,
        );
      }
    }
    _notifyProgressChanged();
    if (!mounted) return;
    setState(() {
      _isFinished = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final int total = widget.entries.length;
    if (total == 0) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          leading: _TrapsBackButton(onPressed: () => Navigator.of(context).pop()),
          title: const Text('Egzamin z Samych Pułapek'),
        ),
        body: const Center(child: Text('Brak pytań w zestawie.')),
      );
    }

    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 680.0);

    if (_isFinished) {
      int earnedPoints = 0;
      int maxPoints = 0;
      int correctCount = 0;
      final List<ExamTrapEntry> wrongEntries = <ExamTrapEntry>[];

      for (final entry in widget.entries) {
        maxPoints += entry.question.points;
        final int? selected = _selectedAnswers[entry.question.id];
        final bool ok =
            selected != null && _isSelectionCorrect(selected, entry.question);
        if (ok) {
          earnedPoints += entry.question.points;
          correctCount++;
        } else {
          wrongEntries.add(entry);
        }
      }

      // Próg zaliczenia proporcjonalny do WORD (68/74 ≈ 91.9%).
      final int passThreshold = (maxPoints * 68 / 74).ceil();
      final bool passed = earnedPoints >= passThreshold;

      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leadingWidth: 60,
          leading: _TrapsBackButton(
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            'Wynik: Egzamin z Pułapek ($total)',
            style: AppTypography.titleLarge.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: uiWidth,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  key: const Key('trap_32_exam_result_card'),
                  padding: const EdgeInsets.all(20),
                  borderColor: passed ? colors.success : colors.error,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        passed
                            ? '🏆 ZALICZONO EGZAMIN Z PUŁAPEK!'
                            : '⚠️ NIEZALICZONO — WYMAGA POWTÓRKI',
                        style: AppTypography.titleLarge.copyWith(
                          color: passed ? colors.success : colors.error,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Wynik punktowy: $earnedPoints / $maxPoints pkt (próg: $passThreshold pkt) • Poprawne: $correctCount / $total',
                        style: AppTypography.bodyMedium.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (wrongEntries.isNotEmpty)
                        FilledButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ExamTrapSolverScreen(
                                  entries: wrongEntries,
                                  initialIndex: 0,
                                  licenseCode: widget.licenseCode,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.build_circle_outlined),
                          label: Text(
                            'Przećwicz błędne pułapki (${wrongEntries.length})',
                          ),
                        ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Wróć do Top 100 Pułapek'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                for (final entry in wrongEntries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${entry.wordTrapCategory.shortLabelPl} • #${entry.question.id} (${entry.question.points} pkt)',
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            entry.question.getQuestion(_langCode),
                            style: AppTypography.bodyMedium.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            entry.trapReason,
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    final ExamTrapEntry currentEntry = widget.entries[_currentIndex];
    final QuestionModel q = currentEntry.question;
    final int? selected = _selectedAnswers[q.id];
    final List<String> answers = q.getAnswers(_langCode);
    final bool isLast = _currentIndex >= total - 1;

    return Scaffold(
      key: const Key('exam_trap_32_challenge_screen'),
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leadingWidth: 60,
        leading: _TrapsBackButton(
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '🔥 Egzamin z Pułapek (${_currentIndex + 1} / $total)',
              style: AppTypography.titleMedium.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '${currentEntry.wordTrapCategory.shortLabelPl} • ${q.points} pkt • Bez podpowiedzi',
              style: AppTypography.labelSmall.copyWith(
                color: colors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_currentIndex + 1) / total,
            minHeight: 4,
            backgroundColor: colors.surfaceElevated,
            valueColor: AlwaysStoppedAnimation<Color>(colors.error),
          ),
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: uiWidth,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExamMediaViewer(
                  key: ValueKey('trap32_media_${q.id}'),
                  mediaFileName: q.mediaFileName,
                  mediaType: q.mediaType,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    q.getQuestion(_langCode),
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyLarge.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                      height: 1.45,
                    ),
                  ),
                ),
                if (q.isYesNo)
                  YesNoAnswerBar(
                    selectedValue: selected,
                    correctAnswer: q.correctAnswer,
                    mode: AnswerMode.exam,
                    onSelected: (choice) => _selectAnswer(q, choice),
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
                    mode: AnswerMode.exam,
                    onSelected: (choice) => _selectAnswer(q, choice),
                  ),
              ],
            ),
          ),
        ),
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
                    OutlinedButton.icon(
                      onPressed: _currentIndex > 0
                          ? () => setState(() => _currentIndex--)
                          : null,
                      icon: const Icon(Icons.arrow_back_rounded, size: 17),
                      label: const Text('Poprzednie'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('trap_32_next_or_finish_btn'),
                        onPressed: () {
                          if (isLast) {
                            _confirmAndFinishExam();
                          } else {
                            setState(() => _currentIndex++);
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              isLast ? colors.error : colors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 48),
                        ),
                        icon: Icon(
                          isLast
                              ? Icons.flag_rounded
                              : Icons.arrow_forward_rounded,
                        ),
                        label: Text(
                          isLast ? 'Zakończ i oceń (32)' : 'Następne pytanie',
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

