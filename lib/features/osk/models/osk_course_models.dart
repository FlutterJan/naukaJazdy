import 'package:flutter/foundation.dart';

/// Bloki tematyczne kursu teoretycznego OSK (grupowanie modułów na mapie kursu i karcie zajęć).
enum OskModuleBlock {
  rulesAndSigns,
  maneuversAndSafety,
  vehicleAndTech,
  rescueAndLaw,
}

/// Wiersz tabeli porównawczej „Wolno vs Nie wolno” lub kontrastu dwóch przepisów na slajdzie OSK.
@immutable
class OskSlideComparisonRow {
  final String leftLabelPl;
  final String rightLabelPl;
  final bool leftGood;
  final bool rightGood;

  const OskSlideComparisonRow({
    required this.leftLabelPl,
    required this.rightLabelPl,
    this.leftGood = true,
    this.rightGood = false,
  });

  OskSlideComparisonRow copyWith({
    String? leftLabelPl,
    String? rightLabelPl,
    bool? leftGood,
    bool? rightGood,
  }) {
    return OskSlideComparisonRow(
      leftLabelPl: leftLabelPl ?? this.leftLabelPl,
      rightLabelPl: rightLabelPl ?? this.rightLabelPl,
      leftGood: leftGood ?? this.leftGood,
      rightGood: rightGood ?? this.rightGood,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'leftLabelPl': leftLabelPl,
        'rightLabelPl': rightLabelPl,
        'leftGood': leftGood,
        'rightGood': rightGood,
      };

  factory OskSlideComparisonRow.fromJson(Map<String, dynamic> json) {
    return OskSlideComparisonRow(
      leftLabelPl: (json['leftLabelPl'] as String?) ?? '',
      rightLabelPl: (json['rightLabelPl'] as String?) ?? '',
      leftGood: (json['leftGood'] as bool?) ?? true,
      rightGood: (json['rightGood'] as bool?) ?? false,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OskSlideComparisonRow &&
        other.leftLabelPl == leftLabelPl &&
        other.rightLabelPl == rightLabelPl &&
        other.leftGood == leftGood &&
        other.rightGood == rightGood;
  }

  @override
  int get hashCode =>
      Object.hash(leftLabelPl, rightLabelPl, leftGood, rightGood);
}

/// Wbudowane mikro-pytanie kontrolne na końcu slajdu wykładowego OSK.
@immutable
class OskSlideInlineCheck {
  final String questionPl;
  final List<String> optionsPl;
  final int correctOptionIndex;
  final String explanationPl;

  const OskSlideInlineCheck({
    required this.questionPl,
    required this.optionsPl,
    required this.correctOptionIndex,
    required this.explanationPl,
  });

  OskSlideInlineCheck copyWith({
    String? questionPl,
    List<String>? optionsPl,
    int? correctOptionIndex,
    String? explanationPl,
  }) {
    return OskSlideInlineCheck(
      questionPl: questionPl ?? this.questionPl,
      optionsPl: optionsPl ?? this.optionsPl,
      correctOptionIndex: correctOptionIndex ?? this.correctOptionIndex,
      explanationPl: explanationPl ?? this.explanationPl,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'questionPl': questionPl,
        'optionsPl': optionsPl,
        'correctOptionIndex': correctOptionIndex,
        'explanationPl': explanationPl,
      };

  factory OskSlideInlineCheck.fromJson(Map<String, dynamic> json) {
    final List<String> parsedOptions =
        ((json['optionsPl'] as List<dynamic>?) ?? const <dynamic>[])
            .map((dynamic e) => e.toString())
            .toList(growable: false);
    final int rawIndex = (json['correctOptionIndex'] as num?)?.toInt() ?? 0;
    final int safeIndex = parsedOptions.isEmpty
        ? 0
        : rawIndex.clamp(0, parsedOptions.length - 1);
    return OskSlideInlineCheck(
      questionPl: (json['questionPl'] as String?) ?? '',
      optionsPl: parsedOptions,
      correctOptionIndex: safeIndex,
      explanationPl: (json['explanationPl'] as String?) ?? '',
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OskSlideInlineCheck &&
        other.questionPl == questionPl &&
        listEquals(other.optionsPl, optionsPl) &&
        other.correctOptionIndex == correctOptionIndex &&
        other.explanationPl == explanationPl;
  }

  @override
  int get hashCode => Object.hash(
        questionPl,
        Object.hashAll(optionsPl),
        correctOptionIndex,
        explanationPl,
      );
}

/// Pojedynczy slajd wykładowy w ramach modułu 30-godzinnego Kursu Teoretycznego OSK.
@immutable
class OskLessonSlide {
  final String id;
  final String titlePl;
  final List<String> bodyParagraphsPl;
  final String keyRuleHighlightPl;
  final List<String> relatedSignCodes;
  final String wordTrapWarningPl;
  final int minimumReadSeconds;
  final String? legalBasisPl;
  final String? mnemonicTipPl;
  final String? practicalExamplePl;
  final String? visualDiagramId;
  final List<OskSlideComparisonRow> comparisonRows;
  final OskSlideInlineCheck? inlineCheck;

  const OskLessonSlide({
    required this.id,
    required this.titlePl,
    required this.bodyParagraphsPl,
    required this.keyRuleHighlightPl,
    this.relatedSignCodes = const <String>[],
    required this.wordTrapWarningPl,
    this.minimumReadSeconds = 30,
    this.legalBasisPl,
    this.mnemonicTipPl,
    this.practicalExamplePl,
    this.visualDiagramId,
    this.comparisonRows = const <OskSlideComparisonRow>[],
    this.inlineCheck,
  });

  OskLessonSlide copyWith({
    String? id,
    String? titlePl,
    List<String>? bodyParagraphsPl,
    String? keyRuleHighlightPl,
    List<String>? relatedSignCodes,
    String? wordTrapWarningPl,
    int? minimumReadSeconds,
    String? legalBasisPl,
    String? mnemonicTipPl,
    String? practicalExamplePl,
    String? visualDiagramId,
    List<OskSlideComparisonRow>? comparisonRows,
    OskSlideInlineCheck? inlineCheck,
  }) {
    return OskLessonSlide(
      id: id ?? this.id,
      titlePl: titlePl ?? this.titlePl,
      bodyParagraphsPl: bodyParagraphsPl ?? this.bodyParagraphsPl,
      keyRuleHighlightPl: keyRuleHighlightPl ?? this.keyRuleHighlightPl,
      relatedSignCodes: relatedSignCodes ?? this.relatedSignCodes,
      wordTrapWarningPl: wordTrapWarningPl ?? this.wordTrapWarningPl,
      minimumReadSeconds: minimumReadSeconds ?? this.minimumReadSeconds,
      legalBasisPl: legalBasisPl ?? this.legalBasisPl,
      mnemonicTipPl: mnemonicTipPl ?? this.mnemonicTipPl,
      practicalExamplePl: practicalExamplePl ?? this.practicalExamplePl,
      visualDiagramId: visualDiagramId ?? this.visualDiagramId,
      comparisonRows: comparisonRows ?? this.comparisonRows,
      inlineCheck: inlineCheck ?? this.inlineCheck,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'titlePl': titlePl,
        'bodyParagraphsPl': bodyParagraphsPl,
        'keyRuleHighlightPl': keyRuleHighlightPl,
        'relatedSignCodes': relatedSignCodes,
        'wordTrapWarningPl': wordTrapWarningPl,
        'minimumReadSeconds': minimumReadSeconds,
        if (legalBasisPl != null) 'legalBasisPl': legalBasisPl,
        if (mnemonicTipPl != null) 'mnemonicTipPl': mnemonicTipPl,
        if (practicalExamplePl != null)
          'practicalExamplePl': practicalExamplePl,
        if (visualDiagramId != null) 'visualDiagramId': visualDiagramId,
        if (comparisonRows.isNotEmpty)
          'comparisonRows': comparisonRows
              .map((OskSlideComparisonRow r) => r.toJson())
              .toList(),
        if (inlineCheck != null) 'inlineCheck': inlineCheck!.toJson(),
      };

  factory OskLessonSlide.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawComparisonRows =
        (json['comparisonRows'] as List<dynamic>?) ?? const <dynamic>[];
    final dynamic rawInlineCheck = json['inlineCheck'];
    return OskLessonSlide(
      id: (json['id'] as String?) ?? '',
      titlePl: (json['titlePl'] as String?) ?? '',
      bodyParagraphsPl: ((json['bodyParagraphsPl'] as List<dynamic>?) ??
              const <dynamic>[])
          .map((dynamic e) => e.toString())
          .toList(growable: false),
      keyRuleHighlightPl: (json['keyRuleHighlightPl'] as String?) ?? '',
      relatedSignCodes: ((json['relatedSignCodes'] as List<dynamic>?) ??
              const <dynamic>[])
          .map((dynamic e) => e.toString())
          .toList(growable: false),
      wordTrapWarningPl: (json['wordTrapWarningPl'] as String?) ?? '',
      minimumReadSeconds:
          ((json['minimumReadSeconds'] as num?)?.toInt() ?? 30).clamp(5, 600),
      legalBasisPl: json['legalBasisPl'] as String?,
      mnemonicTipPl: json['mnemonicTipPl'] as String?,
      practicalExamplePl: json['practicalExamplePl'] as String?,
      visualDiagramId: json['visualDiagramId'] as String?,
      comparisonRows: rawComparisonRows
          .whereType<Map<String, dynamic>>()
          .map(OskSlideComparisonRow.fromJson)
          .toList(growable: false),
      inlineCheck: rawInlineCheck is Map<String, dynamic>
          ? OskSlideInlineCheck.fromJson(rawInlineCheck)
          : null,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OskLessonSlide &&
        other.id == id &&
        other.titlePl == titlePl &&
        listEquals(other.bodyParagraphsPl, bodyParagraphsPl) &&
        other.keyRuleHighlightPl == keyRuleHighlightPl &&
        listEquals(other.relatedSignCodes, relatedSignCodes) &&
        other.wordTrapWarningPl == wordTrapWarningPl &&
        other.minimumReadSeconds == minimumReadSeconds &&
        other.legalBasisPl == legalBasisPl &&
        other.mnemonicTipPl == mnemonicTipPl &&
        other.practicalExamplePl == practicalExamplePl &&
        other.visualDiagramId == visualDiagramId &&
        listEquals(other.comparisonRows, comparisonRows) &&
        other.inlineCheck == inlineCheck;
  }

  @override
  int get hashCode => Object.hash(
        id,
        titlePl,
        Object.hashAll(bodyParagraphsPl),
        keyRuleHighlightPl,
        Object.hashAll(relatedSignCodes),
        wordTrapWarningPl,
        minimumReadSeconds,
        legalBasisPl,
        mnemonicTipPl,
        practicalExamplePl,
        visualDiagramId,
        Object.hashAll(comparisonRows),
        inlineCheck,
      );
}

/// Pojedynczy moduł tematyczny kursu OSK z przypisanym wymiarem godzin lekcyjnych.
@immutable
class OskModule {
  final int moduleNumber;
  final String id;
  final String titlePl;
  final String subtitlePl;
  final int legalHoursCount;
  final List<int> relatedThematicCategoryIndices;
  final List<String> topicKeywordsPl;
  final List<OskLessonSlide> slides;
  final int passingQuizScorePercent;
  final OskModuleBlock block;

  const OskModule({
    required this.moduleNumber,
    required this.id,
    required this.titlePl,
    required this.subtitlePl,
    required this.legalHoursCount,
    this.relatedThematicCategoryIndices = const <int>[],
    this.topicKeywordsPl = const <String>[],
    this.slides = const <OskLessonSlide>[],
    this.passingQuizScorePercent =
        OskCourseCurriculumModel.defaultPassingQuizPercent,
    this.block = OskModuleBlock.rulesAndSigns,
  });

  /// Unikalne, znormalizowane kody znaków drogowych zebrane ze wszystkich slajdów modułu.
  List<String> get relatedSignCodes {
    final Set<String> seen = <String>{};
    final List<String> result = <String>[];
    for (final OskLessonSlide slide in slides) {
      for (final String rawCode in slide.relatedSignCodes) {
        final String normalized = rawCode.trim().toUpperCase();
        if (normalized.isNotEmpty && seen.add(normalized)) {
          result.add(normalized);
        }
      }
    }
    return List<String>.unmodifiable(result);
  }

  /// Wymiar czasu w minutach zegarowych (1 godzina lekcyjna = 45 minut).
  int get legalMinutesCount =>
      legalHoursCount * OskCourseCurriculumModel.lessonHourMinutes;

  /// Łączny minimalny czas czytania wszystkich slajdów modułu w sekundach.
  int get totalMinimumReadSeconds => slides.fold<int>(
        0,
        (int sum, OskLessonSlide slide) => sum + slide.minimumReadSeconds,
      );

  OskModule copyWith({
    int? moduleNumber,
    String? id,
    String? titlePl,
    String? subtitlePl,
    int? legalHoursCount,
    List<int>? relatedThematicCategoryIndices,
    List<String>? topicKeywordsPl,
    List<OskLessonSlide>? slides,
    int? passingQuizScorePercent,
    OskModuleBlock? block,
  }) {
    return OskModule(
      moduleNumber: moduleNumber ?? this.moduleNumber,
      id: id ?? this.id,
      titlePl: titlePl ?? this.titlePl,
      subtitlePl: subtitlePl ?? this.subtitlePl,
      legalHoursCount: legalHoursCount ?? this.legalHoursCount,
      relatedThematicCategoryIndices:
          relatedThematicCategoryIndices ?? this.relatedThematicCategoryIndices,
      topicKeywordsPl: topicKeywordsPl ?? this.topicKeywordsPl,
      slides: slides ?? this.slides,
      passingQuizScorePercent:
          passingQuizScorePercent ?? this.passingQuizScorePercent,
      block: block ?? this.block,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'moduleNumber': moduleNumber,
        'id': id,
        'titlePl': titlePl,
        'subtitlePl': subtitlePl,
        'legalHoursCount': legalHoursCount,
        'relatedThematicCategoryIndices': relatedThematicCategoryIndices,
        'topicKeywordsPl': topicKeywordsPl,
        'slides': slides.map((OskLessonSlide s) => s.toJson()).toList(),
        'passingQuizScorePercent': passingQuizScorePercent,
        'block': block.name,
      };

  factory OskModule.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawSlides =
        (json['slides'] as List<dynamic>?) ?? const <dynamic>[];
    return OskModule(
      moduleNumber: (json['moduleNumber'] as num?)?.toInt() ?? 1,
      id: (json['id'] as String?) ?? '',
      titlePl: (json['titlePl'] as String?) ?? '',
      subtitlePl: (json['subtitlePl'] as String?) ?? '',
      legalHoursCount: (json['legalHoursCount'] as num?)?.toInt() ?? 2,
      relatedThematicCategoryIndices:
          ((json['relatedThematicCategoryIndices'] as List<dynamic>?) ??
                  const <dynamic>[])
              .whereType<num>()
              .map((num e) => e.toInt())
              .toList(growable: false),
      topicKeywordsPl:
          ((json['topicKeywordsPl'] as List<dynamic>?) ?? const <dynamic>[])
              .map((dynamic e) => e.toString())
              .where((String e) => e.trim().isNotEmpty)
              .toList(growable: false),
      slides: rawSlides
          .whereType<Map<String, dynamic>>()
          .map(OskLessonSlide.fromJson)
          .toList(growable: false),
      passingQuizScorePercent:
          ((json['passingQuizScorePercent'] as num?)?.toInt() ??
                  OskCourseCurriculumModel.defaultPassingQuizPercent)
              .clamp(1, 100),
      block: _parseModuleBlock(json['block'] as String?),
    );
  }

  static OskModuleBlock _parseModuleBlock(String? raw) {
    if (raw == null) return OskModuleBlock.rulesAndSigns;
    for (final OskModuleBlock value in OskModuleBlock.values) {
      if (value.name == raw) return value;
    }
    return OskModuleBlock.rulesAndSigns;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OskModule &&
        other.moduleNumber == moduleNumber &&
        other.id == id &&
        other.titlePl == titlePl &&
        other.subtitlePl == subtitlePl &&
        other.legalHoursCount == legalHoursCount &&
        listEquals(
          other.relatedThematicCategoryIndices,
          relatedThematicCategoryIndices,
        ) &&
        listEquals(other.topicKeywordsPl, topicKeywordsPl) &&
        listEquals(other.slides, slides) &&
        other.passingQuizScorePercent == passingQuizScorePercent &&
        other.block == block;
  }

  @override
  int get hashCode => Object.hash(
        moduleNumber,
        id,
        titlePl,
        subtitlePl,
        legalHoursCount,
        Object.hashAll(relatedThematicCategoryIndices),
        Object.hashAll(topicKeywordsPl),
        Object.hashAll(slides),
        passingQuizScorePercent,
        block,
      );
}

/// Pełny program 30-godzinnego Kursu Teoretycznego OSK zgodny z Rozporządzeniem
/// Ministra Infrastruktury (22 moduły = 30 godzin lekcyjnych po 45 min = 1350 min).
@immutable
class OskCourseCurriculumModel {
  static const int requiredTotalLegalHours = 30;
  static const int lessonHourMinutes = 45;
  static const int requiredTotalLegalMinutes =
      requiredTotalLegalHours * lessonHourMinutes;
  static const int totalModulesCount = 22;
  static const int defaultPassingQuizPercent = 80;

  final String id;
  final String titlePl;
  final String legalBasisPl;
  final List<OskModule> modules;

  const OskCourseCurriculumModel({
    required this.id,
    required this.titlePl,
    required this.legalBasisPl,
    required this.modules,
  });

  /// Suma godzin lekcyjnych we wszystkich modułach programu.
  int get totalLegalHours => modules.fold<int>(
        0,
        (int sum, OskModule module) => sum + module.legalHoursCount,
      );

  /// Suma minut zegarowych kursu (30 × 45 min = 1350 min).
  int get totalLegalMinutes => totalLegalHours * lessonHourMinutes;

  /// Łączna liczba slajdów we wszystkich modułach.
  int get totalSlidesCount => modules.fold<int>(
        0,
        (int sum, OskModule module) => sum + module.slides.length,
      );

  /// Czy program spełnia wymóg ustawowy (22 moduły i dokładnie 30h lekcyjnych = 1350 min).
  bool get isLegallyCompliant =>
      modules.length == totalModulesCount &&
      totalLegalHours == requiredTotalLegalHours &&
      totalLegalMinutes == requiredTotalLegalMinutes;

  /// Zwraca moduł o podanym numerze (`1..22`) lub `null`, jeśli nie istnieje.
  OskModule? moduleByNumber(int moduleNumber) {
    for (final OskModule module in modules) {
      if (module.moduleNumber == moduleNumber) {
        return module;
      }
    }
    return null;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'titlePl': titlePl,
        'legalBasisPl': legalBasisPl,
        'modules': modules.map((OskModule m) => m.toJson()).toList(),
      };

  factory OskCourseCurriculumModel.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawModules =
        (json['modules'] as List<dynamic>?) ?? const <dynamic>[];
    return OskCourseCurriculumModel(
      id: (json['id'] as String?) ?? 'osk_curriculum_b_v1',
      titlePl: (json['titlePl'] as String?) ??
          'Kurs Teoretyczny OSK – Kat. B (30h lekcyjnych)',
      legalBasisPl: (json['legalBasisPl'] as String?) ??
          'Rozporządzenie Ministra Infrastruktury w sprawie szkolenia osób ubiegających się o uprawnienia do kierowania pojazdami',
      modules: rawModules
          .whereType<Map<String, dynamic>>()
          .map(OskModule.fromJson)
          .toList(growable: false),
    );
  }

  /// Domyślna struktura 22 modułów (łącznie 30h lekcyjnych = 1350 min).
  factory OskCourseCurriculumModel.standardCategoryB() {
    return OskCourseCurriculumModel(
      id: 'osk_curriculum_cat_b_2026',
      titlePl: '30-Godzinny Kurs Teoretyczny OSK (Kat. B)',
      legalBasisPl:
          'Rozporządzenie Ministra Infrastruktury i Budownictwa w sprawie szkolenia osób ubiegających się o uprawnienia do kierowania pojazdami, instruktorów i wykładowców (30 godz. lekcyjnych × 45 min)',
      modules: List<OskModule>.unmodifiable(<OskModule>[
        _baseModule(
          number: 1,
          hours: 2,
          block: OskModuleBlock.rulesAndSigns,
          title: 'Podstawowe pojęcia PoRD, drogi, skrzyżowania i hierarchia',
          subtitle: 'Uczestnicy ruchu, obszary i 4-stopniowa hierarchia poleceń',
          categories: const <int>[7, 12, 6],
          signs: const <String>['D-1', 'A-7', 'B-20'],
        ),
        _baseModule(
          number: 2,
          hours: 1,
          block: OskModuleBlock.rulesAndSigns,
          title: 'Obszar zabudowany, strefa zamieszkania, strefa ruchu i droga wewnętrzna',
          subtitle: 'Zasady prędkości, pierwszeństwa pieszych i parkowania w strefach',
          categories: const <int>[3, 14, 12],
          signs: const <String>['D-42', 'D-40', 'D-52'],
        ),
        _baseModule(
          number: 3,
          hours: 2,
          block: OskModuleBlock.rulesAndSigns,
          title: 'Kierujący ruchem i sygnalizacja świetlna (S-1..S-7)',
          subtitle: '6 postaw policjanta, strzałka warunkowa S-2 i sygnalizatory kierunkowe',
          categories: const <int>[5, 6],
          signs: const <String>['S-1', 'S-2', 'S-3'],
        ),
        _baseModule(
          number: 4,
          hours: 1,
          block: OskModuleBlock.rulesAndSigns,
          title: 'Znaki ostrzegawcze (A-1..A-34) i tabliczki T',
          subtitle: 'Odległości ustawiania znaków A (do 100 m vs 150–300 m)',
          categories: const <int>[0],
          signs: const <String>['A-7', 'A-5', 'A-15'],
        ),
        _baseModule(
          number: 5,
          hours: 1,
          block: OskModuleBlock.rulesAndSigns,
          title: 'Znaki zakazu (B-1..B-44) cz. 1 — ruch, skręt, wyprzedzanie, wymiary',
          subtitle: 'Zakazy ruchu i wjazdu, zakazy skrętu/zawracania i gabarytów',
          categories: const <int>[1],
          signs: const <String>['B-1', 'B-2', 'B-21', 'B-25'],
        ),
        _baseModule(
          number: 6,
          hours: 1,
          block: OskModuleBlock.rulesAndSigns,
          title: 'Znaki zakazu (B) cz. 2 — prędkość, postój i odwoływanie zakazów',
          subtitle: 'B-33, B-35/B-36, strefy B-43 oraz reguły odwoływania zakazów',
          categories: const <int>[1, 10],
          signs: const <String>['B-33', 'B-35', 'B-36', 'B-43'],
        ),
        _baseModule(
          number: 7,
          hours: 1,
          block: OskModuleBlock.rulesAndSigns,
          title: 'Znaki nakazu (C-1..C-19) i znaki informacyjne (D-1..D-53)',
          subtitle: 'Obowiązki kierujących, pierwszeństwo, jednokierunkowe i buspasy',
          categories: const <int>[2, 3],
          signs: const <String>['C-12', 'C-13', 'D-1', 'D-3'],
        ),
        _baseModule(
          number: 8,
          hours: 1,
          block: OskModuleBlock.rulesAndSigns,
          title: 'Znaki kierunku (E), uzupełniające (F), dodatkowe (G), T i poziome (P)',
          subtitle: 'Drogowskazy, linie ciągłe P-4, P-21 i żółte oznakowanie',
          categories: const <int>[4, 3],
          signs: const <String>['P-4', 'P-21', 'G-1a'],
        ),
        _baseModule(
          number: 9,
          hours: 2,
          block: OskModuleBlock.maneuversAndSafety,
          title: 'Pierwszeństwo na skrzyżowaniach cz. 1 — równorzędne i włączanie',
          subtitle: 'Reguła prawej ręki, skręt w lewo, tramwaj i włączanie do ruchu',
          categories: const <int>[7, 12],
          signs: const <String>['A-5'],
        ),
        _baseModule(
          number: 10,
          hours: 2,
          block: OskModuleBlock.maneuversAndSafety,
          title: 'Pierwszeństwo na skrzyżowaniach cz. 2 — łamane, STOP i ronda',
          subtitle: 'Pierwszeństwo łamane D-1+T-6a, B-20 STOP oraz ruch okrężny C-12',
          categories: const <int>[7],
          signs: const <String>['D-1', 'A-7', 'B-20', 'C-12', 'T-6a'],
        ),
        _baseModule(
          number: 11,
          hours: 1,
          block: OskModuleBlock.maneuversAndSafety,
          title: 'Prędkość dopuszczalna, bezpieczna i odstęp (v/2)',
          subtitle: 'Limity prędkości w Polsce, odstęp v/2 i fizyka hamowania',
          categories: const <int>[8],
          signs: const <String>['B-33', 'D-42', 'D-7', 'D-9'],
        ),
        _baseModule(
          number: 12,
          hours: 2,
          block: OskModuleBlock.maneuversAndSafety,
          title: 'Wyprzedzanie (art. 24 PoRD) — warunki i zakazy',
          subtitle: 'Wyprzedzanie z prawej strony (2 vs 3 pasy) i ustawowe zakazy',
          categories: const <int>[9],
          signs: const <String>['B-25', 'P-4', 'D-6'],
        ),
        _baseModule(
          number: 13,
          hours: 1,
          block: OskModuleBlock.maneuversAndSafety,
          title: 'Omijanie, wymijanie, suwak, zawracanie i cofanie',
          subtitle: 'Jazda na suwak (art. 22 ust. 4a) oraz zakazy cofania i zawracania',
          categories: const <int>[9],
          signs: const <String>['B-23', 'D-37'],
        ),
        _baseModule(
          number: 14,
          hours: 1,
          block: OskModuleBlock.maneuversAndSafety,
          title: 'Zatrzymanie i postój (art. 46–50 PoRD)',
          subtitle: 'Zakazy 10 m / 15 m / 1,5 m i parkowanie na chodniku',
          categories: const <int>[10],
          signs: const <String>['B-35', 'B-36'],
        ),
        _baseModule(
          number: 15,
          hours: 1,
          block: OskModuleBlock.maneuversAndSafety,
          title: 'Piesi, rowerzyści, hulajnogi elektryczne, UTO i UWR',
          subtitle: 'Przejścia dla pieszych, przejazdy rowerowe i odstęp min. 1 m',
          categories: const <int>[11],
          signs: const <String>['D-6', 'D-6a', 'D-6b', 'C-13'],
        ),
        _baseModule(
          number: 16,
          hours: 1,
          block: OskModuleBlock.maneuversAndSafety,
          title: 'Przejazdy kolejowe, tramwaje, autobusy i pojazdy uprzywilejowane',
          subtitle: 'Kategorie przejazdów, słupki G-1a..c, art. 18 i korytarz życia',
          categories: const <int>[7, 12, 14],
          signs: const <String>['G-1a', 'G-3', 'G-4'],
        ),
        _baseModule(
          number: 17,
          hours: 1,
          block: OskModuleBlock.maneuversAndSafety,
          title: 'Autostrady (D-9), drogi ekspresowe (D-7), tunele i awaria',
          subtitle: 'Odstęp 5 m w tunelu, trójkąt ostrzegawczy i holowanie',
          categories: const <int>[14, 21],
          signs: const <String>['D-9', 'D-7', 'D-37'],
        ),
        _baseModule(
          number: 18,
          hours: 1,
          block: OskModuleBlock.maneuversAndSafety,
          title: 'Światła zewnętrzne pojazdu i jazda w trudnych warunkach',
          subtitle: '9 rodzajów świateł, dzienne vs mijania i przeciwmgłowe (< 50 m)',
          categories: const <int>[13, 15],
          signs: const <String>['A-15', 'A-30'],
        ),
        _baseModule(
          number: 19,
          hours: 1,
          block: OskModuleBlock.maneuversAndSafety,
          title: 'Przewóz osób, dzieci, ładunków oraz przyczepy (B / Kod 96 / B+E)',
          subtitle: 'Foteliki, pasy, ładunki wystające i limity DMC przyczep',
          categories: const <int>[17, 16],
          signs: const <String>[],
        ),
        _baseModule(
          number: 20,
          hours: 2,
          block: OskModuleBlock.vehicleAndTech,
          title: 'Budowa pojazdu, Zadanie 1 WORD, ADAS/EV i Eco-Driving',
          subtitle: 'Płyny, opony 1,6 mm, ABS/ESP, auta elektryczne i Eco-Driving',
          categories: const <int>[15, 17],
          signs: const <String>['A-15'],
        ),
        _baseModule(
          number: 21,
          hours: 2,
          block: OskModuleBlock.rescueAndLaw,
          title: 'Pierwsza pomoc przedmedyczna (ERC 2026) i wypadek (art. 44)',
          subtitle: 'Ocena oddechu 10 s, RKO 30:2, AED i bezpieczeństwo na miejscu',
          categories: const <int>[20, 19],
          signs: const <String>[],
        ),
        _baseModule(
          number: 22,
          hours: 2,
          block: OskModuleBlock.rescueAndLaw,
          title: 'Dokumenty, badania (3-2-1), alkohol, punkty karne i egzamin WORD',
          subtitle: 'Progi 0,2‰ i 0,5‰, punkty 20/24, recydywa i egzamin WORD',
          categories: const <int>[16, 18],
          signs: const <String>[],
        ),
      ]),
    );
  }

  static OskModule _baseModule({
    required int number,
    required int hours,
    required OskModuleBlock block,
    required String title,
    required String subtitle,
    required List<int> categories,
    required List<String> signs,
  }) {
    final String padded = number.toString().padLeft(2, '0');
    return OskModule(
      moduleNumber: number,
      id: 'osk_module_$padded',
      titlePl: title,
      subtitlePl: subtitle,
      legalHoursCount: hours,
      block: block,
      relatedThematicCategoryIndices: categories,
      slides: <OskLessonSlide>[
        OskLessonSlide(
          id: 'osk_m${padded}_s01',
          titlePl: '$title — Wprowadzenie i podstawa prawna',
          bodyParagraphsPl: <String>[
            subtitle,
            'Moduł realizuje $hours godz. lekcyjnych (${hours * lessonHourMinutes} minut) zgodnie z programem szkolenia kandydatów na kierowców.',
          ],
          keyRuleHighlightPl:
              'Każdy uczestnik ruchu drogowego jest obowiązany zachować ostrożność i stosować się do hierarchii norm na drodze.',
          relatedSignCodes: signs,
          wordTrapWarningPl:
              'Na egzaminie WORD zwracaj uwagę na wyjątki od reguł ogólnych oraz dokładne brzmienie pytania.',
          minimumReadSeconds: 30,
        ),
      ],
    );
  }
}

/// Zapis pojedynczego pytania z oficjalnego egzaminu wewnętrznego OSK (1 z 32).
@immutable
class OskInternalExamQuestionRecord {
  final int questionId;
  final int officialNumber;
  final String officialQuestionCode;
  final int points;
  final String selectedAnswer;
  final String correctAnswer;
  final bool isCorrect;
  final int timeSpentSeconds;

  const OskInternalExamQuestionRecord({
    required this.questionId,
    required this.officialNumber,
    this.officialQuestionCode = '',
    int? points,
    int? pointsValue,
    required this.selectedAnswer,
    required this.correctAnswer,
    required this.isCorrect,
    this.timeSpentSeconds = 0,
  }) : points = pointsValue ?? points ?? 1;

  /// Alias dla wartości punktowej pytania (`1`, `2` lub `3`).
  int get pointsValue => points;

  /// Zwraca oficjalny kod pytania (lub numer porządkowy, gdy kod jest pusty).
  String get resolvedOfficialQuestionCode =>
      officialQuestionCode.trim().isNotEmpty
          ? officialQuestionCode.trim()
          : officialNumber.toString();

  Map<String, dynamic> toJson() => <String, dynamic>{
        'questionId': questionId,
        'officialNumber': officialNumber,
        'officialQuestionCode': resolvedOfficialQuestionCode,
        'points': points,
        'pointsValue': points,
        'selectedAnswer': selectedAnswer,
        'correctAnswer': correctAnswer,
        'isCorrect': isCorrect,
        'timeSpentSeconds': timeSpentSeconds,
      };

  factory OskInternalExamQuestionRecord.fromJson(Map<String, dynamic> json) {
    final int officialNumber = (json['officialNumber'] as num?)?.toInt() ?? 0;
    final int parsedPoints = ((json['pointsValue'] as num?) ??
                (json['points'] as num?))
            ?.toInt() ??
        1;
    return OskInternalExamQuestionRecord(
      questionId: (json['questionId'] as num?)?.toInt() ?? 0,
      officialNumber: officialNumber,
      officialQuestionCode:
          (json['officialQuestionCode'] as String?) ?? officialNumber.toString(),
      points: parsedPoints.clamp(1, 3),
      selectedAnswer: (json['selectedAnswer'] as String?) ?? '',
      correctAnswer: (json['correctAnswer'] as String?) ?? '',
      isCorrect: (json['isCorrect'] as bool?) ?? false,
      timeSpentSeconds:
          ((json['timeSpentSeconds'] as num?)?.toInt() ?? 0).clamp(0, 3600),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OskInternalExamQuestionRecord &&
        other.questionId == questionId &&
        other.officialNumber == officialNumber &&
        other.officialQuestionCode == officialQuestionCode &&
        other.points == points &&
        other.selectedAnswer == selectedAnswer &&
        other.correctAnswer == correctAnswer &&
        other.isCorrect == isCorrect &&
        other.timeSpentSeconds == timeSpentSeconds;
  }

  @override
  int get hashCode => Object.hash(
        questionId,
        officialNumber,
        officialQuestionCode,
        points,
        selectedAnswer,
        correctAnswer,
        isCorrect,
        timeSpentSeconds,
      );
}

/// Pełny rekord podejścia do oficjalnego egzaminu wewnętrznego OSK (32 pytania, X/74 pkt).
@immutable
class OskInternalExamAttemptRecord {
  static const int requiredQuestionCount = 32;
  static const int maxPoints = 74;
  static const int passingPoints = 68;

  final String attemptId;
  final DateTime attemptedAt;
  final int score;
  final int maxScore;
  final int durationSeconds;
  final List<OskInternalExamQuestionRecord> questions;
  final int focusLostCount;
  final int integrityScorePercent;
  final bool terminatedByIntegrityGuard;
  final String integrityNote;

  const OskInternalExamAttemptRecord({
    required this.attemptId,
    required this.attemptedAt,
    required this.score,
    this.maxScore = maxPoints,
    this.durationSeconds = 0,
    required this.questions,
    this.focusLostCount = 0,
    this.integrityScorePercent = 100,
    this.terminatedByIntegrityGuard = false,
    this.integrityNote = '',
  });

  /// Czy egzamin został zdany (wymagane co najmniej 68/74 pkt i brak przerwania za naruszenie samodzielności).
  bool get passed => !terminatedByIntegrityGuard && score >= passingPoints;

  /// Sformatowany wynik punktowy w formacie `X/74`.
  String get formattedScore => '$score/$maxScore';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'attemptId': attemptId,
        'attemptedAt': attemptedAt.toIso8601String(),
        'score': score,
        'maxScore': maxScore,
        'durationSeconds': durationSeconds,
        'questions': questions
            .map((OskInternalExamQuestionRecord q) => q.toJson())
            .toList(),
        'focusLostCount': focusLostCount,
        'integrityScorePercent': integrityScorePercent,
        'terminatedByIntegrityGuard': terminatedByIntegrityGuard,
        'integrityNote': integrityNote,
      };

  factory OskInternalExamAttemptRecord.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawQuestions =
        (json['questions'] as List<dynamic>?) ?? const <dynamic>[];
    return OskInternalExamAttemptRecord(
      attemptId: (json['attemptId'] as String?) ?? '',
      attemptedAt: DateTime.tryParse((json['attemptedAt'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      score: (json['score'] as num?)?.toInt() ?? 0,
      maxScore: (json['maxScore'] as num?)?.toInt() ?? maxPoints,
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      questions: rawQuestions
          .whereType<Map<String, dynamic>>()
          .map(OskInternalExamQuestionRecord.fromJson)
          .toList(growable: false),
      focusLostCount: (json['focusLostCount'] as num?)?.toInt() ?? 0,
      integrityScorePercent:
          (json['integrityScorePercent'] as num?)?.toInt() ?? 100,
      terminatedByIntegrityGuard:
          (json['terminatedByIntegrityGuard'] as bool?) ?? false,
      integrityNote: (json['integrityNote'] as String?) ?? '',
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OskInternalExamAttemptRecord &&
        other.attemptId == attemptId &&
        other.attemptedAt == attemptedAt &&
        other.score == score &&
        other.maxScore == maxScore &&
        other.durationSeconds == durationSeconds &&
        listEquals(other.questions, questions) &&
        other.focusLostCount == focusLostCount &&
        other.integrityScorePercent == integrityScorePercent &&
        other.terminatedByIntegrityGuard == terminatedByIntegrityGuard &&
        other.integrityNote == integrityNote;
  }

  @override
  int get hashCode => Object.hash(
        attemptId,
        attemptedAt,
        score,
        maxScore,
        durationSeconds,
        Object.hashAll(questions),
        focusLostCount,
        integrityScorePercent,
        terminatedByIntegrityGuard,
        integrityNote,
      );
}

/// Postęp kursanta w 30-godzinnym Kursie Teoretycznym OSK („Przepustka do Auta”).
@immutable
class OskStudentCourseProgress {
  static const int requiredTopTrapsMastered = 80;
  static const int maxAllowedUnresolvedMistakes = 0;

  final String studentFullName;
  final String pkkNumber;
  final String oskSchoolName;
  final String oskAccessCode;
  final Set<String> completedSlideIds;
  final Map<int, int> moduleQuizBestScores;
  final Map<int, int> activeStudySecondsPerModule;
  final List<OskInternalExamAttemptRecord> internalExamAttempts;
  final DateTime? updatedAt;

  /// Opcjonalny program kursu używany do weryfikacji slajdów przy sekwencyjnym odblokowywaniu.
  final OskCourseCurriculumModel? _curriculum;

  const OskStudentCourseProgress({
    this.studentFullName = '',
    this.pkkNumber = '',
    this.oskSchoolName = '',
    this.oskAccessCode = '',
    this.completedSlideIds = const <String>{},
    this.moduleQuizBestScores = const <int, int>{},
    this.activeStudySecondsPerModule = const <int, int>{},
    this.internalExamAttempts = const <OskInternalExamAttemptRecord>[],
    this.updatedAt,
    OskCourseCurriculumModel? curriculum,
  }) : _curriculum = curriculum;

  OskCourseCurriculumModel get _resolvedCurriculum =>
      _curriculum ?? OskCourseCurriculumModel.standardCategoryB();

  /// Zwraca kopię postępu powiązaną z konkretnym programem nauczania.
  OskStudentCourseProgress withCurriculum(OskCourseCurriculumModel curriculum) {
    return OskStudentCourseProgress(
      studentFullName: studentFullName,
      pkkNumber: pkkNumber,
      oskSchoolName: oskSchoolName,
      oskAccessCode: oskAccessCode,
      completedSlideIds: completedSlideIds,
      moduleQuizBestScores: moduleQuizBestScores,
      activeStudySecondsPerModule: activeStudySecondsPerModule,
      internalExamAttempts: internalExamAttempts,
      updatedAt: updatedAt,
      curriculum: curriculum,
    );
  }

  /// Moduł 1 jest zawsze odblokowany. Moduł `N` (`2..22`) jest odblokowany wyłącznie
  /// wtedy, gdy wszystkie slajdy Modułu `N-1` zostały przeczytane ORAZ test kontrolny
  /// Modułu `N-1` został zaliczony na co najmniej 80% (`passingQuizScorePercent`).
  bool isModuleUnlocked(
    int moduleNumber, {
    OskCourseCurriculumModel? curriculum,
  }) {
    if (moduleNumber < 1 ||
        moduleNumber > OskCourseCurriculumModel.totalModulesCount) {
      return false;
    }
    if (moduleNumber == 1) {
      return true;
    }

    final OskCourseCurriculumModel activeCurriculum =
        curriculum ?? _resolvedCurriculum;
    final OskModule? previousModule =
        activeCurriculum.moduleByNumber(moduleNumber - 1);
    if (previousModule == null) {
      return false;
    }

    final bool allPrevSlidesCompleted = previousModule.slides.every(
      (OskLessonSlide slide) => completedSlideIds.contains(slide.id),
    );
    if (!allPrevSlidesCompleted) {
      return false;
    }

    final int prevBestScore =
        moduleQuizBestScores[previousModule.moduleNumber] ?? 0;
    return prevBestScore >= previousModule.passingQuizScorePercent;
  }

  /// Czy wszystkie 22 moduły wykładowe zostały zaliczone na >= 80%.
  bool get areAllModulesCompleted {
    final OskCourseCurriculumModel activeCurriculum = _resolvedCurriculum;
    for (int moduleNumber = 1;
        moduleNumber <= OskCourseCurriculumModel.totalModulesCount;
        moduleNumber++) {
      final OskModule? module = activeCurriculum.moduleByNumber(moduleNumber);
      final int requiredScore = module?.passingQuizScorePercent ??
          OskCourseCurriculumModel.defaultPassingQuizPercent;
      final int bestScore = moduleQuizBestScores[moduleNumber] ?? 0;
      if (bestScore < requiredScore) {
        return false;
      }
    }
    return true;
  }

  /// Czy kursant zdał oficjalny egzamin wewnętrzny (>= 68/74 pkt).
  bool get hasPassedInternalExam => internalExamAttempts.any(
        (OskInternalExamAttemptRecord attempt) => attempt.passed,
      );

  /// Najlepszy wynik punktowy ze wszystkich podejść do egzaminu wewnętrznego.
  int get bestInternalExamScore {
    int best = 0;
    for (final OskInternalExamAttemptRecord attempt in internalExamAttempts) {
      if (attempt.score > best) {
        best = attempt.score;
      }
    }
    return best;
  }

  /// Łączny przepracowany czas nauki we wszystkich modułach (w sekundach).
  int get totalActiveStudySeconds => activeStudySecondsPerModule.values
      .fold<int>(0, (int sum, int sec) => sum + sec);

  /// Warunek dopuszczenia do jazd praktycznych w aucie („Przepustka do Auta”).
  /// Zwraca `true` wyłącznie wtedy, gdy:
  /// 1. Ukończono wszystkie 22 moduły wykładowe (`areAllModulesCompleted`),
  /// 2. Zaliczono wymagany próg w Top 100 Pułapek WORD i nie ma nierozwiązanych błędów,
  /// 3. Zdano Oficjalny Egzamin Wewnętrzny Teoretyczny z wynikiem >= 68/74 pkt.
  bool isReadyForCarPracticalLessons({
    required int topTrapsMastered,
    required int unresolvedMistakesCount,
  }) {
    if (!areAllModulesCompleted) {
      return false;
    }
    if (topTrapsMastered < requiredTopTrapsMastered) {
      return false;
    }
    if (unresolvedMistakesCount > maxAllowedUnresolvedMistakes) {
      return false;
    }
    if (!hasPassedInternalExam) {
      return false;
    }
    return true;
  }

  OskStudentCourseProgress copyWith({
    String? studentFullName,
    String? pkkNumber,
    String? oskSchoolName,
    String? oskAccessCode,
    Set<String>? completedSlideIds,
    Map<int, int>? moduleQuizBestScores,
    Map<int, int>? activeStudySecondsPerModule,
    List<OskInternalExamAttemptRecord>? internalExamAttempts,
    DateTime? updatedAt,
    OskCourseCurriculumModel? curriculum,
  }) {
    return OskStudentCourseProgress(
      studentFullName: studentFullName ?? this.studentFullName,
      pkkNumber: pkkNumber ?? this.pkkNumber,
      oskSchoolName: oskSchoolName ?? this.oskSchoolName,
      oskAccessCode: oskAccessCode ?? this.oskAccessCode,
      completedSlideIds: completedSlideIds ?? this.completedSlideIds,
      moduleQuizBestScores: moduleQuizBestScores ?? this.moduleQuizBestScores,
      activeStudySecondsPerModule:
          activeStudySecondsPerModule ?? this.activeStudySecondsPerModule,
      internalExamAttempts: internalExamAttempts ?? this.internalExamAttempts,
      updatedAt: updatedAt ?? this.updatedAt,
      curriculum: curriculum ?? _curriculum,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'studentFullName': studentFullName,
        'pkkNumber': pkkNumber,
        'oskSchoolName': oskSchoolName,
        'oskAccessCode': oskAccessCode,
        'completedSlideIds': completedSlideIds.toList()..sort(),
        'moduleQuizBestScores': moduleQuizBestScores.map(
          (int key, int value) => MapEntry<String, int>(key.toString(), value),
        ),
        'activeStudySecondsPerModule': activeStudySecondsPerModule.map(
          (int key, int value) => MapEntry<String, int>(key.toString(), value),
        ),
        'internalExamAttempts': internalExamAttempts
            .map((OskInternalExamAttemptRecord a) => a.toJson())
            .toList(),
        if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
      };

  factory OskStudentCourseProgress.fromJson(
    Map<String, dynamic> json, {
    OskCourseCurriculumModel? curriculum,
  }) {
    final Set<String> slides =
        ((json['completedSlideIds'] as List<dynamic>?) ?? const <dynamic>[])
            .where((dynamic e) => e != null)
            .map((dynamic e) => e.toString().trim())
            .where((String id) => id.isNotEmpty)
            .toSet();

    // Automatyczna migracja ze starszej wersji 15-modułowej do 22 modułów:
    // zachowuje wszystkie zaliczone slajdy, wyniki quizów oraz czas nauki
    // bez wyrzucania błędów przy starszej lub niepełnej strukturze JSON.
    final Map<int, int> quizScores = _parseIntMap(
      json['moduleQuizBestScores'],
      minKey: 1,
      maxKey: OskCourseCurriculumModel.totalModulesCount,
      minValue: 0,
      maxValue: 100,
    );
    final Map<int, int> studySeconds = _parseIntMap(
      json['activeStudySecondsPerModule'],
      minKey: 1,
      maxKey: OskCourseCurriculumModel.totalModulesCount,
      minValue: 0,
    );

    final List<dynamic> rawAttempts =
        (json['internalExamAttempts'] as List<dynamic>?) ?? const <dynamic>[];
    final List<OskInternalExamAttemptRecord> attempts = rawAttempts
        .whereType<Map<String, dynamic>>()
        .map(OskInternalExamAttemptRecord.fromJson)
        .toList(growable: false);

    return OskStudentCourseProgress(
      studentFullName: (json['studentFullName'] as String?) ?? '',
      pkkNumber: (json['pkkNumber'] as String?) ?? '',
      oskSchoolName: (json['oskSchoolName'] as String?) ?? '',
      oskAccessCode: (json['oskAccessCode'] as String?) ?? '',
      completedSlideIds: Set<String>.unmodifiable(slides),
      moduleQuizBestScores: Map<int, int>.unmodifiable(quizScores),
      activeStudySecondsPerModule: Map<int, int>.unmodifiable(studySeconds),
      internalExamAttempts:
          List<OskInternalExamAttemptRecord>.unmodifiable(attempts),
      updatedAt: json['updatedAt'] is String
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
      curriculum: curriculum,
    );
  }

  static Map<int, int> _parseIntMap(
    dynamic raw, {
    int? minKey,
    int? maxKey,
    int? minValue,
    int? maxValue,
  }) {
    if (raw is! Map) {
      return const <int, int>{};
    }
    final Map<int, int> result = <int, int>{};
    raw.forEach((dynamic key, dynamic value) {
      final int? parsedKey = int.tryParse(key.toString());
      final int? parsedVal = value is num
          ? value.toInt()
          : int.tryParse(value?.toString() ?? '');
      if (parsedKey == null || parsedVal == null) {
        return;
      }
      if (minKey != null && parsedKey < minKey) {
        return;
      }
      if (maxKey != null && parsedKey > maxKey) {
        return;
      }
      int normalizedVal = parsedVal;
      if (minValue != null && normalizedVal < minValue) {
        normalizedVal = minValue;
      }
      if (maxValue != null && normalizedVal > maxValue) {
        normalizedVal = maxValue;
      }
      result[parsedKey] = normalizedVal;
    });
    return result;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OskStudentCourseProgress &&
        other.studentFullName == studentFullName &&
        other.pkkNumber == pkkNumber &&
        other.oskSchoolName == oskSchoolName &&
        other.oskAccessCode == oskAccessCode &&
        setEquals(other.completedSlideIds, completedSlideIds) &&
        mapEquals(other.moduleQuizBestScores, moduleQuizBestScores) &&
        mapEquals(
          other.activeStudySecondsPerModule,
          activeStudySecondsPerModule,
        ) &&
        listEquals(other.internalExamAttempts, internalExamAttempts) &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        studentFullName,
        pkkNumber,
        oskSchoolName,
        oskAccessCode,
        Object.hashAll(completedSlideIds),
        Object.hashAll(moduleQuizBestScores.entries),
        Object.hashAll(activeStudySecondsPerModule.entries),
        Object.hashAll(internalExamAttempts),
        updatedAt,
      );
}
