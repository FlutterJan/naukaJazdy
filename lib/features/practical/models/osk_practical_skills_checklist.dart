import 'package:flutter/foundation.dart';

/// Kategoria zadań praktycznych zgodnie z Rozporządzeniem w sprawie egzaminowania.
enum OskPracticalSkillCategory {
  maneuveringYard('Plac manewrowy'),
  parking('Manewry parkowania'),
  intersectionsAndCity('Skrzyżowania i ruch miejski'),
  dynamicsAndHighSpeed('Dynamika i drogi szybkiego ruchu');

  final String labelPl;

  const OskPracticalSkillCategory(this.labelPl);
}

/// Czterostopniowa skala opanowania zadania egzaminacyjnego WORD (0..3).
enum OskPracticalSkillLevel {
  notPracticed(0, 'Niećwiczone', '0'),
  needsInstructorHelp(1, 'Wymaga pomocy instruktora', '1'),
  minorErrors(2, 'Poprawnie z drobnymi błędami', '2'),
  masteredForWord(3, 'Opanowane na egzamin WORD', '3');

  final int value;
  final String labelPl;
  final String shortCode;

  const OskPracticalSkillLevel(this.value, this.labelPl, this.shortCode);

  static OskPracticalSkillLevel fromValue(int value) {
    return switch (value) {
      <= 0 => OskPracticalSkillLevel.notPracticed,
      1 => OskPracticalSkillLevel.needsInstructorHelp,
      2 => OskPracticalSkillLevel.minorErrors,
      _ => OskPracticalSkillLevel.masteredForWord,
    };
  }
}

/// Definicja pojedynczego z 20 obowiązkowych zadań egzaminacyjnych WORD.
@immutable
class OskPracticalSkillItem {
  final String id;
  final int number;
  final String titlePl;
  final OskPracticalSkillCategory category;
  final String? wordCriteriaPl;

  const OskPracticalSkillItem({
    required this.id,
    required this.number,
    required this.titlePl,
    required this.category,
    this.wordCriteriaPl,
  });
}

/// Karta Opanowania 20 Obowiązkowych Zadań Egzaminacyjnych w Ruchu Drogowym.
@immutable
class OskPracticalSkillsChecklist {
  static const int maxLevel = 3;
  static const int totalSkillsCount = 20;
  static const int maxTotalScore = totalSkillsCount * maxLevel;

  /// Oficjalna lista 20 obowiązkowych umiejętności na egzamin praktyczny kat. B.
  static const List<OskPracticalSkillItem> mandatorySkills =
      <OskPracticalSkillItem>[
    // Plac manewrowy (1-3)
    OskPracticalSkillItem(
      id: 'skill_01_fluids_lights',
      number: 1,
      titlePl: 'Płyny pod maską i światła',
      category: OskPracticalSkillCategory.maneuveringYard,
      wordCriteriaPl: 'Zadanie 1: sprawdzenie 2 wylosowanych elementów w 5 min',
    ),
    OskPracticalSkillItem(
      id: 'skill_02_arc_drive',
      number: 2,
      titlePl: 'Jazda po łuku do przodu i tyłu',
      category: OskPracticalSkillCategory.maneuveringYard,
      wordCriteriaPl: 'Płynna jazda pasem ruchu bez najeżdżania na linie i pachołki',
    ),
    OskPracticalSkillItem(
      id: 'skill_03_hill_start',
      number: 3,
      titlePl: 'Ruszanie na wzniesieniu z hamulca postojowego',
      category: OskPracticalSkillCategory.maneuveringYard,
      wordCriteriaPl: 'Ruszanie bez stoczenia pojazdu powyżej 0,2 m i zgaśnięcia silnika',
    ),

    // Manewry parkowania (4-7)
    OskPracticalSkillItem(
      id: 'skill_04_perpendicular_parking',
      number: 4,
      titlePl: 'Parkowanie prostopadłe (wjazd przodem i tyłem)',
      category: OskPracticalSkillCategory.parking,
      wordCriteriaPl: '1 korekta toru jazdy, zachowanie linii stanowiska',
    ),
    OskPracticalSkillItem(
      id: 'skill_05_angled_parking',
      number: 5,
      titlePl: 'Parkowanie skośne',
      category: OskPracticalSkillCategory.parking,
      wordCriteriaPl: 'Właściwe ustawienie pojazdu i bezpieczny wyjazd',
    ),
    OskPracticalSkillItem(
      id: 'skill_06_parallel_parking',
      number: 6,
      titlePl: 'Parkowanie równoległe między dwoma pojazdami',
      category: OskPracticalSkillCategory.parking,
      wordCriteriaPl: 'Wjazd tyłem z obserwacją otoczenia i 1 dopuszczalną korektą',
    ),
    OskPracticalSkillItem(
      id: 'skill_07_reverse_u_turn',
      number: 7,
      titlePl: 'Zawracanie z użyciem biegu wstecznego',
      category: OskPracticalSkillCategory.parking,
      wordCriteriaPl: 'Z wykorzystaniem infrastruktury (brama, wjazd) bez zmuszania innych do hamowania',
    ),

    // Skrzyżowania i ruch miejski (8-13)
    OskPracticalSkillItem(
      id: 'skill_08_equal_intersections',
      number: 8,
      titlePl: 'Skrzyżowania równorzędne (prawa ręka)',
      category: OskPracticalSkillCategory.intersectionsAndCity,
      wordCriteriaPl: 'Ustąpienie pierwszeństwa pojazdom nadjeżdżającym z prawej strony',
    ),
    OskPracticalSkillItem(
      id: 'skill_09_broken_priority_t6a',
      number: 9,
      titlePl: 'Skrzyżowania ze znakami pierwszeństwa łamanego T-6a',
      category: OskPracticalSkillCategory.intersectionsAndCity,
      wordCriteriaPl: 'Prawidłowe sygnalizowanie kierunkowskazem oraz ocena pierwszeństwa',
    ),
    OskPracticalSkillItem(
      id: 'skill_10_traffic_lights_s1_s3',
      number: 10,
      titlePl: 'Skrzyżowania z sygnalizacją świetlną S-1/S-2/S-3',
      category: OskPracticalSkillCategory.intersectionsAndCity,
      wordCriteriaPl: 'Bezwzględne zatrzymanie przed warunkową strzałką S-2',
    ),
    OskPracticalSkillItem(
      id: 'skill_11_roundabouts_tram',
      number: 11,
      titlePl: 'Skrzyżowania o ruchu okrężnym (ronda, w tym z tramwajem)',
      category: OskPracticalSkillCategory.intersectionsAndCity,
      wordCriteriaPl: 'Zajęcie właściwego pasa, kierunkowskaz przy zjeździe, pierwszeństwo tramwaju',
    ),
    OskPracticalSkillItem(
      id: 'skill_12_tram_rail_crossings',
      number: 12,
      titlePl: 'Przejazdy tramwajowe i kolejowe',
      category: OskPracticalSkillCategory.intersectionsAndCity,
      wordCriteriaPl: 'Rozglądanie się w obie strony i zakaz wjazdu bez możliwości zjazdu',
    ),
    OskPracticalSkillItem(
      id: 'skill_13_pedestrians_cyclists',
      number: 13,
      titlePl: 'Przejścia dla pieszych i przejazdy dla rowerzystów',
      category: OskPracticalSkillCategory.intersectionsAndCity,
      wordCriteriaPl: 'Ustąpienie pieszemu wchodzącemu na przejście oraz rowerzyście na przejeździe',
    ),

    // Dynamika i drogi szybkiego ruchu (14-20)
    OskPracticalSkillItem(
      id: 'skill_14_lane_change_zipper',
      number: 14,
      titlePl: 'Zmiana pasa ruchu i zasada jazdy na suwak',
      category: OskPracticalSkillCategory.dynamicsAndHighSpeed,
      wordCriteriaPl: 'Lusterko, kierunkowskaz, martwe pole i płynne włączenie do ruchu',
    ),
    OskPracticalSkillItem(
      id: 'skill_15_overtaking_passing',
      number: 15,
      titlePl: 'Wyprzedzanie i omijanie przeszkód',
      category: OskPracticalSkillCategory.dynamicsAndHighSpeed,
      wordCriteriaPl: 'Bezpieczny odstęp boczny (min. 1 m od rowerzysty) i dobra widoczność',
    ),
    OskPracticalSkillItem(
      id: 'skill_16_expressway_extra_urban',
      number: 16,
      titlePl: 'Jazda poza obszarem zabudowanym / droga ekspresowa lub dwujezdniowa (>70 km/h)',
      category: OskPracticalSkillCategory.dynamicsAndHighSpeed,
      wordCriteriaPl: 'Dynamiczne rozpędzanie, pas rozbiegowy, utrzymanie prędkości bezpiecznej',
    ),
    OskPracticalSkillItem(
      id: 'skill_17_targeted_braking',
      number: 17,
      titlePl: 'Hamowanie do zatrzymania we wskazanym przez egzaminatora miejscu',
      category: OskPracticalSkillCategory.dynamicsAndHighSpeed,
      wordCriteriaPl: 'Płynne wytracanie prędkości i zatrzymanie w wyznaczonym punkcie',
    ),
    OskPracticalSkillItem(
      id: 'skill_18_emergency_braking',
      number: 18,
      titlePl: 'Hamowanie awaryjne',
      category: OskPracticalSkillCategory.dynamicsAndHighSpeed,
      wordCriteriaPl: 'Zdecydowane wciśnięcie hamulca zasadniczego i sprzęgła do zatrzymania',
    ),
    OskPracticalSkillItem(
      id: 'skill_19_eco_driving',
      number: 19,
      titlePl: 'Jazda energooszczędna (Eco-Driving i hamowanie silnikiem)',
      category: OskPracticalSkillCategory.dynamicsAndHighSpeed,
      wordCriteriaPl: 'Zmiana biegów przy 1800–2600 obr./min oraz hamowanie silnikiem',
    ),
    OskPracticalSkillItem(
      id: 'skill_20_internal_practical_exam',
      number: 20,
      titlePl: 'Egzamin Wewnętrzny Praktyczny OSK (Plac + Miasto)',
      category: OskPracticalSkillCategory.dynamicsAndHighSpeed,
      wordCriteriaPl: 'Pozytywny wynik próby generalnej pod okiem instruktora prowadzącego',
    ),
  ];

  final Map<String, int> ratings;
  final DateTime? updatedAt;
  final String instructorNote;

  const OskPracticalSkillsChecklist({
    required this.ratings,
    this.updatedAt,
    this.instructorNote = '',
  });

  factory OskPracticalSkillsChecklist.empty() {
    return OskPracticalSkillsChecklist(
      ratings: <String, int>{
        for (final OskPracticalSkillItem skill in mandatorySkills) skill.id: 0,
      },
    );
  }

  factory OskPracticalSkillsChecklist.fromJson(Map<String, dynamic> json) {
    final Map<String, int> parsed = <String, int>{
      for (final OskPracticalSkillItem skill in mandatorySkills) skill.id: 0,
    };

    final dynamic rawRatings = json['ratings'];
    if (rawRatings is Map) {
      for (final OskPracticalSkillItem skill in mandatorySkills) {
        final dynamic rawVal = rawRatings[skill.id];
        if (rawVal is num) {
          parsed[skill.id] = rawVal.toInt().clamp(0, maxLevel);
        }
      }
    }

    final String? rawUpdated = json['updatedAt'] as String?;
    return OskPracticalSkillsChecklist(
      ratings: Map<String, int>.unmodifiable(parsed),
      updatedAt: rawUpdated != null ? DateTime.tryParse(rawUpdated) : null,
      instructorNote: (json['instructorNote'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'ratings': ratings,
      'updatedAt': updatedAt?.toIso8601String(),
      'instructorNote': instructorNote,
    };
  }

  int levelValueFor(String skillId) =>
      (ratings[skillId] ?? 0).clamp(0, maxLevel);

  OskPracticalSkillLevel levelFor(String skillId) =>
      OskPracticalSkillLevel.fromValue(levelValueFor(skillId));

  int get totalScore {
    int sum = 0;
    for (final OskPracticalSkillItem skill in mandatorySkills) {
      sum += levelValueFor(skill.id);
    }
    return sum;
  }

  /// Dokładny procent gotowości praktycznej do egzaminu WORD (0..100).
  int get readinessPercent =>
      ((totalScore / maxTotalScore) * 100).round().clamp(0, 100);

  String get readinessLabel => 'Gotowość praktyczna do WORD: $readinessPercent%';

  int get masteredCount => mandatorySkills
      .where((OskPracticalSkillItem s) => levelValueFor(s.id) == maxLevel)
      .length;

  int get unpracticedCount => mandatorySkills
      .where((OskPracticalSkillItem s) => levelValueFor(s.id) == 0)
      .length;

  bool get isInternalPracticalExamPassed =>
      levelValueFor('skill_20_internal_practical_exam') == maxLevel;

  /// Lista manewrów, które trzeba jeszcze przećwiczyć na ostatnich godzinach (ocena < 3),
  /// posortowana od najniższej oceny (0 -> 1 -> 2), a następnie wg numeru zadania.
  List<OskPracticalSkillItem> get skillsNeedingPractice {
    final List<OskPracticalSkillItem> pending = mandatorySkills
        .where((OskPracticalSkillItem s) => levelValueFor(s.id) < maxLevel)
        .toList();
    pending.sort((OskPracticalSkillItem a, OskPracticalSkillItem b) {
      final int levelCmp = levelValueFor(a.id).compareTo(levelValueFor(b.id));
      if (levelCmp != 0) return levelCmp;
      return a.number.compareTo(b.number);
    });
    return List<OskPracticalSkillItem>.unmodifiable(pending);
  }

  OskPracticalSkillsChecklist copyWithSkillLevel(
    String skillId,
    int level, {
    DateTime? now,
  }) {
    final Map<String, int> next = Map<String, int>.from(ratings);
    next[skillId] = level.clamp(0, maxLevel);
    return OskPracticalSkillsChecklist(
      ratings: Map<String, int>.unmodifiable(next),
      updatedAt: now ?? DateTime.now(),
      instructorNote: instructorNote,
    );
  }

  OskPracticalSkillsChecklist copyWithNote(String note, {DateTime? now}) {
    return OskPracticalSkillsChecklist(
      ratings: ratings,
      updatedAt: now ?? DateTime.now(),
      instructorNote: note,
    );
  }
}
