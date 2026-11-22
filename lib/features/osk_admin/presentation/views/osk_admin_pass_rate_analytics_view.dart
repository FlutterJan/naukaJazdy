import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/signs/classroom_board_screen.dart';

/// Wpis pojedynczego działu tematycznego na mapie cieplnej błędów szkoły OSK.
@immutable
class SchoolTopicWeaknessEntry {
  final int topicNumber;
  final String title;
  final int errorRatePercent;
  final int mistakesCountThisMonth;
  final int totalAnswersThisMonth;
  final List<String> recommendedSignCodes;
  final String sampleTrapNote;

  const SchoolTopicWeaknessEntry({
    required this.topicNumber,
    required this.title,
    required this.errorRatePercent,
    required this.mistakesCountThisMonth,
    required this.totalAnswersThisMonth,
    required this.recommendedSignCodes,
    required this.sampleTrapNote,
  });
}

/// Model pytania z bazy Ministerstwa w zestawieniu Top 10 najtrudniejszych pytań OSK.
@immutable
class OskTopFailedQuestion {
  final int rank;
  final String officialCode;
  final String category;
  final int points;
  final int topicNumber;
  final String topicName;
  final int errorRatePercent;
  final int wrongAttemptsCount;
  final String questionText;
  final String correctAnswer;
  final String legalBasis;
  final String aiInstructorExplanation;
  final String instructorLectureTip;
  final List<String> relatedSignCodes;

  const OskTopFailedQuestion({
    required this.rank,
    required this.officialCode,
    required this.category,
    required this.points,
    required this.topicNumber,
    required this.topicName,
    required this.errorRatePercent,
    required this.wrongAttemptsCount,
    required this.questionText,
    required this.correctAnswer,
    required this.legalBasis,
    required this.aiInstructorExplanation,
    required this.instructorLectureTip,
    required this.relatedSignCodes,
  });
}

/// Wynik symulacji pozycji szkoły w rankingu zdawalności Starostwa Powiatowego.
@immutable
class OskStarostwoSimulationResult {
  final int currentFirstAttemptPassRatePercent;
  final int nationalAveragePassRatePercent;
  final int predictedWordPassRatePercent;
  final int rankWithoutGate;
  final int simulatedRank;
  final int totalSchoolsInDistrict;
  final int eligibleStudentsCount;

  const OskStarostwoSimulationResult({
    required this.currentFirstAttemptPassRatePercent,
    required this.nationalAveragePassRatePercent,
    required this.predictedWordPassRatePercent,
    required this.rankWithoutGate,
    required this.simulatedRank,
    required this.totalSchoolsInDistrict,
    required this.eligibleStudentsCount,
  });

  int get rankGain => math.max(0, rankWithoutGate - simulatedRank);
  int get passRateDeltaPercent =>
      predictedWordPassRatePercent - currentFirstAttemptPassRatePercent;
}

/// Tryb sortowania działów w mapie cieplnej.
enum SchoolHeatmapSortMode {
  highestErrorRate('Najwyższy % błędów'),
  curriculumOrder('Kolejność działów 1–22');

  final String label;
  const SchoolHeatmapSortMode(this.label);
}

/// Zaawansowany moduł analityczny dla kierownika i wykładowców szkoły jazdy:
/// „Analityka Zdawalności OSK & Mapa Cieplna Błędów Kursantów”.
class OskAdminPassRateAnalyticsView extends StatefulWidget {
  final OskAdminState adminState;
  final void Function(SchoolTopicWeaknessEntry entry)? onOpenClassroomBoard;
  final void Function(SchoolTopicWeaknessEntry entry, int recipientCount)?
      onSendRevisionPacket;

  const OskAdminPassRateAnalyticsView({
    super.key,
    required this.adminState,
    this.onOpenClassroomBoard,
    this.onSendRevisionPacket,
  });

  @override
  State<OskAdminPassRateAnalyticsView> createState() =>
      _OskAdminPassRateAnalyticsViewState();
}

class _OskAdminPassRateAnalyticsViewState
    extends State<OskAdminPassRateAnalyticsView> {
  bool _mandatoryGateEnabled = true;
  int _internalExamPassThreshold = 68;
  SchoolHeatmapSortMode _sortMode = SchoolHeatmapSortMode.highestErrorRate;
  String _heatmapFilterQuery = '';
  final Set<int> _sentPacketTopics = <int>{};
  int? _expandedAiQuestionRank = 1;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  OskStarostwoSimulationResult _computeSimulation() {
    final List<OskAdminStudentRecord> students = widget.adminState.students;
    final List<OskAdminStudentRecord> attempted = students
        .where((OskAdminStudentRecord s) => s.internalExamScore != null)
        .toList();

    final int passedFirstAttempt = attempted
        .where((OskAdminStudentRecord s) =>
            s.internalExamScore! >= 68 && s.internalExamAttempts <= 1)
        .length;

    final int rawFirstAttemptRate = attempted.isEmpty
        ? 54
        : ((passedFirstAttempt / attempted.length) * 100).round().clamp(38, 76);

    final int baselineWithoutGate = rawFirstAttemptRate.clamp(48, 56);
    const int nationalAvg = 52;
    const int totalSchools = 38;

    final int gateBonus = _mandatoryGateEnabled
        ? (_internalExamPassThreshold >= 70 ? 37 : 34)
        : 0;
    final int predictedRate =
        (baselineWithoutGate + gateBonus).clamp(48, 94);

    final int rankWithoutGate =
        ((100 - baselineWithoutGate) / 3.2).round().clamp(8, 28);
    final int simulatedRank = _mandatoryGateEnabled
        ? (_internalExamPassThreshold >= 70 ? 1 : 2)
        : rankWithoutGate;

    final int eligibleStudents = students
        .where((OskAdminStudentRecord s) =>
            s.completedModules >= 15 &&
            (s.internalExamScore ?? 0) >= _internalExamPassThreshold)
        .length;

    return OskStarostwoSimulationResult(
      currentFirstAttemptPassRatePercent: baselineWithoutGate,
      nationalAveragePassRatePercent: nationalAvg,
      predictedWordPassRatePercent: predictedRate,
      rankWithoutGate: rankWithoutGate,
      simulatedRank: simulatedRank,
      totalSchoolsInDistrict: totalSchools,
      eligibleStudentsCount: eligibleStudents,
    );
  }

  List<SchoolTopicWeaknessEntry> _buildHeatmapEntries() {
    final List<OskAdminStudentRecord> students = widget.adminState.students;
    final int totalStudents = math.max(1, students.length);

    int countTopicMentions(List<String> keywords) {
      return students.where((OskAdminStudentRecord s) {
        final String lower = s.weakestTopic.toLowerCase();
        return keywords.any((String k) => lower.contains(k));
      }).length;
    }

    final int priorityMentions =
        countTopicMentions(const <String>['pierwszeń', 'skrzyżow', 't-6']);
    final int signalMentions =
        countTopicMentions(const <String>['sygnaliz', 'kierując', 'świetl']);
    final int prohibitionMentions =
        countTopicMentions(const <String>['zakaz', 'b-35', 'b-36', 'postój']);
    final int pedestrianMentions =
        countTopicMentions(const <String>['piesz', 'rower', 'uto', 'hulajn']);

    final List<_RawTopicSeed> seeds = <_RawTopicSeed>[
      _RawTopicSeed(
        number: 8,
        title: 'Pierwszeństwo na skrzyżowaniach',
        baseError: 32 + math.min(6, priorityMentions),
        codes: const <String>['D-1', 'A-7', 'B-20', 'T-6a'],
        trap:
            'Łamane pierwszeństwo z tabliczką T-6a/T-6c oraz zasada prawej ręki przy wyłączonej sygnalizacji.',
      ),
      _RawTopicSeed(
        number: 6,
        title: 'Sygnalizacja świetlna i kierujący ruchem',
        baseError: 27 + math.min(5, signalMentions),
        codes: const <String>['S-1', 'S-2', 'S-3', 'A-29'],
        trap:
            'Warunkowy skręt przy strzałce S-2 (obowiązkowe zatrzymanie przed sygnalizatorem) oraz sygnał kierującego ruchem.',
      ),
      _RawTopicSeed(
        number: 2,
        title: 'Znaki zakazu (B-35, B-36, B-1..B-44)',
        baseError: 21 + math.min(4, prohibitionMentions),
        codes: const <String>['B-35', 'B-36', 'B-37', 'B-38'],
        trap:
            'Rozróżnienie zakazu postoju B-35 (powyżej 1 min) od zakazu zatrzymywania B-36 oraz odwołanie przez skrzyżowanie.',
      ),
      _RawTopicSeed(
        number: 12,
        title: 'Zachowanie wobec pieszych, rowerzystów i UTO',
        baseError: 20 + math.min(4, pedestrianMentions),
        codes: const <String>['D-6', 'D-6b', 'C-13', 'A-16'],
        trap:
            'Pieszy wchodzący na przejście (art. 13 ust. 1a PoRD) oraz zakaz wyprzedzania bezpośrednio przed przejściem.',
      ),
      const _RawTopicSeed(
        number: 10,
        title: 'Manewry na drodze (wyprzedzanie, omijanie, zmiana pasa)',
        baseError: 19,
        codes: <String>['B-25', 'B-26', 'P-4', 'P-2'],
        trap:
            'Zakaz wyprzedzania na skrzyżowaniu o ruchu niekierowanym oraz przy linii ciągłej P-4.',
      ),
      const _RawTopicSeed(
        number: 1,
        title: 'Znaki ostrzegawcze',
        baseError: 17,
        codes: <String>['A-7', 'A-6a', 'A-17', 'A-30'],
        trap:
            'Odległość umieszczania znaków ostrzegawczych poza obszarem zabudowanym (150–300 m) vs w obszarze (do 100 m).',
      ),
      const _RawTopicSeed(
        number: 5,
        title: 'Znaki poziome',
        baseError: 16,
        codes: <String>['P-4', 'P-2', 'P-10', 'P-21'],
        trap:
            'Najeżdżanie na linię podwójną ciągłą P-4 oraz powierzchnię wyłączoną z ruchu P-21.',
      ),
      const _RawTopicSeed(
        number: 9,
        title: 'Prędkość i hamowanie',
        baseError: 15,
        codes: <String>['B-33', 'B-34', 'D-42', 'D-43'],
        trap:
            'Limity prędkości w strefie zamieszkania (20 km/h), obszarze zabudowanym (50 km/h całą dobę) i na drodze S.',
      ),
      const _RawTopicSeed(
        number: 11,
        title: 'Zatrzymanie i postój',
        baseError: 14,
        codes: <String>['B-35', 'B-36', 'D-18', 'T-30a'],
        trap:
            'Minimalna odległość 10 m od przejścia dla pieszych i skrzyżowania oraz 1,5 m szerokości chodnika dla pieszych.',
      ),
      const _RawTopicSeed(
        number: 4,
        title: 'Znaki informacyjne',
        baseError: 13,
        codes: <String>['D-1', 'D-2', 'D-3', 'D-40'],
        trap:
            'Zasady w strefie zamieszkania D-40 (bezwzględne pierwszeństwo pieszego) i na drodze jednokierunkowej D-3.',
      ),
      const _RawTopicSeed(
        number: 7,
        title: 'Sygnały dawane przez osoby uprawnione',
        baseError: 13,
        codes: <String>['S-1', 'B-20', 'A-29', 'D-1'],
        trap:
            'Hierarchia ważności poleceń policjanta przed sygnalizacją świetlną i znakami drogowymi (art. 5 PoRD).',
      ),
      const _RawTopicSeed(
        number: 3,
        title: 'Znaki nakazu',
        baseError: 12,
        codes: <String>['C-2', 'C-5', 'C-12', 'C-9'],
        trap:
            'Rozróżnienie C-12 (ruch okrężny) z A-7 od zwykłego skrzyżowania z wyspą bez podporządkowania.',
      ),
      const _RawTopicSeed(
        number: 15,
        title: 'Ruch na autostradach, ekspresowych i w strefach ruchu',
        baseError: 12,
        codes: <String>['D-9', 'D-7', 'D-52', 'B-32'],
        trap:
            'Korytarz życia, zakaz cofania i zawracania na autostradzie oraz bezpieczny odstęp (połowa prędkości w metrach).',
      ),
      const _RawTopicSeed(
        number: 13,
        title: 'Włączanie się do ruchu',
        baseError: 11,
        codes: <String>['A-7', 'D-41', 'D-40', 'P-14'],
        trap:
            'Obowiązek ustąpienia pierwszeństwa przy wyjeździe ze strefy zamieszkania, obiektu przydrożnego i pasa rozbiegowego.',
      ),
      const _RawTopicSeed(
        number: 14,
        title: 'Używanie świateł i sygnałów dźwiękowych',
        baseError: 11,
        codes: <String>['C-17', 'B-29', 'D-42', 'A-30'],
        trap:
            'Kiedy można użyć świateł przeciwmgłowych przednich i tylnych (przejrzystość < 50 m) oraz świateł do jazdy dziennej.',
      ),
      const _RawTopicSeed(
        number: 21,
        title: 'Pierwsza pomoc',
        baseError: 10,
        codes: <String>['D-14', 'D-21', 'A-30', 'D-18'],
        trap:
            'Sekwencja RKO u dorosłego (30 uciśnięć na głębokość 5–6 cm : 2 oddechy) i ocena oddechu przez 10 s.',
      ),
      const _RawTopicSeed(
        number: 19,
        title: 'Wpływ stanu psychofizycznego na jazdę',
        baseError: 9,
        codes: <String>['A-30', 'B-33', 'D-42', 'A-1'],
        trap:
            'Granica stanu po użyciu alkoholu (0,2–0,5‰) vs stanu nietrzeźwości (> 0,5‰) i czas wydalania alkoholu.',
      ),
      const _RawTopicSeed(
        number: 20,
        title: 'Postępowanie w razie wypadku',
        baseError: 9,
        codes: <String>['A-30', 'D-9', 'D-42', 'B-36'],
        trap:
            'Odległość ustawienia trójkąta ostrzegawczego: w obszarze zabudowanym (tuż za pojazdem/na nim), poza (30–50 m), autostrada (100 m).',
      ),
      const _RawTopicSeed(
        number: 17,
        title: 'Obowiązki kierowcy i dokumenty',
        baseError: 8,
        codes: <String>['D-42', 'B-18', 'B-19', 'D-18'],
        trap:
            'Dopuszczalna masa całkowita kat. B (3,5 t), brak obowiązku wożenia fizycznego prawa jazdy w PL oraz terminy badań.',
      ),
      const _RawTopicSeed(
        number: 18,
        title: 'Bezpieczeństwo i wyposażenie pojazdu',
        baseError: 8,
        codes: <String>['A-30', 'B-33', 'D-18', 'D-40'],
        trap:
            'Obowiązkowe wyposażenie w Polsce (gaśnica ABC + trójkąt ostrzegawczy) i minimalna głębokość bieżnika (1,6 mm).',
      ),
      const _RawTopicSeed(
        number: 22,
        title: 'Holowanie i awarie',
        baseError: 7,
        codes: <String>['D-9', 'B-33', 'A-30', 'D-42'],
        trap:
            'Prędkość holowania (30 km/h w obszarze zabudowanym, 60 km/h poza) oraz zakaz holowania na autostradzie przez inny pojazd niż pomoc drogowa.',
      ),
      const _RawTopicSeed(
        number: 16,
        title: 'Technika kierowania i obsługa pojazdu',
        baseError: 6,
        codes: <String>['A-32', 'A-22', 'A-23', 'A-30'],
        trap:
            'Działanie systemu ABS przy gwałtownym hamowaniu awaryjnym i zasada hamowania silnikiem na długim zjeździe.',
      ),
    ];

    final List<SchoolTopicWeaknessEntry> entries = seeds.map((_RawTopicSeed s) {
      final int answers = (totalStudents * 18) + (23 - s.number) * 6;
      final int mistakes = ((answers * s.baseError) / 100).round();
      return SchoolTopicWeaknessEntry(
        topicNumber: s.number,
        title: s.title,
        errorRatePercent: s.baseError,
        mistakesCountThisMonth: mistakes,
        totalAnswersThisMonth: answers,
        recommendedSignCodes: s.codes,
        sampleTrapNote: s.trap,
      );
    }).toList();

    if (_sortMode == SchoolHeatmapSortMode.highestErrorRate) {
      entries.sort((SchoolTopicWeaknessEntry a, SchoolTopicWeaknessEntry b) {
        final int cmp = b.errorRatePercent.compareTo(a.errorRatePercent);
        return cmp != 0 ? cmp : a.topicNumber.compareTo(b.topicNumber);
      });
    } else {
      entries.sort((SchoolTopicWeaknessEntry a, SchoolTopicWeaknessEntry b) =>
          a.topicNumber.compareTo(b.topicNumber));
    }

    if (_heatmapFilterQuery.trim().isEmpty) {
      return entries;
    }

    final String q = _heatmapFilterQuery.trim().toLowerCase();
    return entries.where((SchoolTopicWeaknessEntry e) {
      return e.title.toLowerCase().contains(q) ||
          e.sampleTrapNote.toLowerCase().contains(q) ||
          e.topicNumber.toString() == q ||
          e.recommendedSignCodes.any((String c) => c.toLowerCase().contains(q));
    }).toList();
  }

  List<OskTopFailedQuestion> _buildTop10Questions() {
    final int scale = math.max(1, (widget.adminState.students.length / 4).round());
    return <OskTopFailedQuestion>[
      OskTopFailedQuestion(
        rank: 1,
        officialCode: 'PYT-B-1042',
        category: 'B',
        points: 3,
        topicNumber: 8,
        topicName: 'Pierwszeństwo na skrzyżowaniach',
        errorRatePercent: 61,
        wrongAttemptsCount: 18 * scale,
        questionText:
            'Zbliżasz się do skrzyżowania ze znakiem D-1 i tabliczką T-6a wskazującą łamany przebieg drogi z pierwszeństwem w lewo. Czy masz obowiązek włączyć lewy kierunkowskaz, jadąc zgodnie z przebiegiem drogi z pierwszeństwem?',
        correctAnswer: 'TAK — zmieniasz kierunek jazdy w lewo na skrzyżowaniu',
        legalBasis: 'Art. 22 ust. 5 ustawy Prawo o ruchu drogowym',
        aiInstructorExplanation:
            'Kierujący ma obowiązek sygnalizować każdą zmianę kierunku jazdy lub pasa ruchu (art. 22 ust. 5 PoRD). Fakt, że jedziesz drogą z pierwszeństwem (T-6a), nie zwalnia z użycia kierunkowskazu przy skręcie w lewo.',
        instructorLectureTip:
            'Na rzutniku porównaj D-1 + T-6a z jazdą na wprost z drogi z pierwszeństwem w podporządkowaną (wtedy kierunkowskazu nie włączamy).',
        relatedSignCodes: const <String>['D-1', 'T-6a', 'A-7'],
      ),
      OskTopFailedQuestion(
        rank: 2,
        officialCode: 'PYT-B-0874',
        category: 'B',
        points: 3,
        topicNumber: 6,
        topicName: 'Sygnalizacja świetlna i kierujący ruchem',
        errorRatePercent: 54,
        wrongAttemptsCount: 16 * scale,
        questionText:
            'Na sygnalizatorze S-2 świeci się sygnał czerwony oraz zielona strzałka zezwalająca na skręt w prawo. Czy możesz płynnie przejechać bez zatrzymania, jeśli na przejściu dla pieszych nikogo nie ma?',
        correctAnswer: 'NIE — musisz zatrzymać się przed sygnalizatorem',
        legalBasis: '§ 96 ust. 3 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        aiInstructorExplanation:
            'Zielona strzałka warunkowa (S-2) nakazuje bezwzględne zatrzymanie się przed sygnalizatorem lub linią zatrzymania P-14, nawet gdy przejście i jezdnia poprzeczna są całkowicie puste.',
        instructorLectureTip:
            'Przypomnij kursantom: brak pełnego zatrzymania na strzałce S-2 na egzaminie WORD oznacza natychmiastowe przerwanie egzaminu praktycznego.',
        relatedSignCodes: const <String>['S-2', 'S-1', 'P-14'],
      ),
      OskTopFailedQuestion(
        rank: 3,
        officialCode: 'PYT-B-1590',
        category: 'B',
        points: 3,
        topicNumber: 12,
        topicName: 'Zachowanie wobec pieszych, rowerzystów i UTO',
        errorRatePercent: 49,
        wrongAttemptsCount: 15 * scale,
        questionText:
            'Zbliżasz się do przejścia dla pieszych na drodze dwupasmowej w jednym kierunku. Pojazd na prawym pasie zwalnia przed przejściem, aby przepuścić pieszego. Czy wolno Ci go wyprzedzić?',
        correctAnswer: 'NIE — zabrania się wyprzedzania na przejściu i bezpośrednio przed nim',
        legalBasis: 'Art. 26 ust. 3 pkt 1 i 2 ustawy Prawo o ruchu drogowym',
        aiInstructorExplanation:
            'Wyprzedzanie na przejściu dla pieszych i bezpośrednio przed nim (poza przejściami o ruchu kierowanym) oraz omijanie pojazdu, który zatrzymał się w celu ustąpienia pieszemu, jest surowo zabronione (mandat 1500 zł i 15 pkt karnych).',
        instructorLectureTip:
            'Omów różnicę między wyprzedzaniem a omijaniem pojazdu stojącego przed przejściem D-6.',
        relatedSignCodes: const <String>['D-6', 'A-16', 'P-10'],
      ),
      OskTopFailedQuestion(
        rank: 4,
        officialCode: 'PYT-B-0318',
        category: 'B',
        points: 2,
        topicNumber: 2,
        topicName: 'Znaki zakazu',
        errorRatePercent: 44,
        wrongAttemptsCount: 13 * scale,
        questionText:
            'Za znakiem B-35 „Zakaz postoju” na drodze dwukierunkowej w obszarze zabudowanym zatrzymujesz samochód na 45 sekund, aby wysadzić pasażera z bagażem. Czy naruszasz przepisy?',
        correctAnswer: 'NIE — znak B-35 dopuszcza postój do 1 minuty',
        legalBasis: '§ 28 ust. 1 Rozporządzenia w sprawie znaków i sygnałów drogowych',
        aiInstructorExplanation:
            'Znak B-35 zakazuje postoju (unieruchomienia pojazdu powyżej 1 minuty). Zatrzymanie na 45 sekund w celu wysadzenia pasażera jest dozwolone — zakazuje go dopiero znak B-36.',
        instructorLectureTip:
            'Wyświetl B-35 obok B-36, B-37 i B-38 na Tablicy Wykładowcy 16:9 i przećwicz zasadę „1 przekreślenie = 1 minuta wolna”.',
        relatedSignCodes: const <String>['B-35', 'B-36', 'B-37', 'B-38'],
      ),
      OskTopFailedQuestion(
        rank: 5,
        officialCode: 'PYT-B-2114',
        category: 'B',
        points: 3,
        topicNumber: 7,
        topicName: 'Sygnały dawane przez osoby uprawnione',
        errorRatePercent: 41,
        wrongAttemptsCount: 12 * scale,
        questionText:
            'Policjant kierujący ruchem stoi przodem do Ciebie z ręką uniesioną pionowo do góry, a jednocześnie na sygnalizatorze świeci się światło zielone. Czy wolno Ci wjechać na skrzyżowanie?',
        correctAnswer: 'NIE — ręka uniesiona do góry oznacza sygnał równoważny ze światłem żółtym',
        legalBasis: 'Art. 5 ust. 1 PoRD oraz § 108 Rozporządzenia w sprawie znaków',
        aiInstructorExplanation:
            'Polecenia osoby uprawnionej stoją najwyżej w hierarchii ważności przed sygnalizacją świetlną. Podniesiona ręka policjanta nakazuje zatrzymanie przed skrzyżowaniem (chyba że zatrzymanie wymagałoby gwałtownego hamowania).',
        instructorLectureTip:
            'Przypomnij piramidę hierarchii: Policjant → Sygnalizacja → Znaki pionowe/poziome → Zasady ogólne.',
        relatedSignCodes: const <String>['S-1', 'A-29', 'B-20'],
      ),
      OskTopFailedQuestion(
        rank: 6,
        officialCode: 'PYT-B-1903',
        category: 'B',
        points: 2,
        topicNumber: 15,
        topicName: 'Ruch na autostradach i drogach ekspresowych',
        errorRatePercent: 38,
        wrongAttemptsCount: 11 * scale,
        questionText:
            'Jedziesz autostradą z prędkością 120 km/h w normalnych warunkach pogodowych. Jaki minimalny odstęp od poprzedzającego pojazdu musisz zachować zgodnie z przepisami?',
        correctAnswer: 'Minimum 60 metrów (połowa prędkości wyrażona w metrach)',
        legalBasis: 'Art. 19 ust. 3a ustawy Prawo o ruchu drogowym',
        aiInstructorExplanation:
            'Na autostradzie i drodze ekspresowej minimalny odstęp między pojazdami wynosi połowę aktualnej prędkości wyrażoną w metrach: przy 120 km/h to 60 m (przy 140 km/h to 70 m).',
        instructorLectureTip:
            'Kursanci często mylą 100 m (tunel / trójkąt na autostradzie) z zasadą połowy prędkości.',
        relatedSignCodes: const <String>['D-9', 'D-7'],
      ),
      OskTopFailedQuestion(
        rank: 7,
        officialCode: 'PYT-B-0642',
        category: 'B',
        points: 3,
        topicNumber: 10,
        topicName: 'Manewry na drodze',
        errorRatePercent: 36,
        wrongAttemptsCount: 10 * scale,
        questionText:
            'Czy na skrzyżowaniu o ruchu okrężnym (oznaczonym znakiem C-12) wolno wyprzedzać inny pojazd silnikowy z prawej strony lub z lewej strony?',
        correctAnswer: 'TAK — na skrzyżowaniu o ruchu okrężnym wyprzedzanie jest dozwolone',
        legalBasis: 'Art. 24 ust. 7 pkt 3 ustawy Prawo o ruchu drogowym',
        aiInstructorExplanation:
            'Ustawa PoRD zakazuje wyprzedzania na skrzyżowaniu z wyjątkiem skrzyżowania o ruchu okrężnym (C-12) lub na którym ruch jest kierowany.',
        instructorLectureTip:
            'Zwróć uwagę na wyjątek: rondo bez znaku C-12 nie jest skrzyżowaniem o ruchu okrężnym w rozumieniu przepisu!',
        relatedSignCodes: const <String>['C-12', 'A-7', 'B-25'],
      ),
      OskTopFailedQuestion(
        rank: 8,
        officialCode: 'PYT-B-2488',
        category: 'B',
        points: 2,
        topicNumber: 3,
        topicName: 'Znaki nakazu i drogi dla rowerów',
        errorRatePercent: 33,
        wrongAttemptsCount: 9 * scale,
        questionText:
            'Wjeżdżasz na skrzyżowanie na którym skręcasz w drogę poprzeczną, a wzdłuż niej biegnie przejazd dla rowerzystów. Kto ma pierwszeństwo: Ty czy rowerzysta jadący na wprost?',
        correctAnswer: 'Rowerzysta znajdujący się na przejeździe ma pierwszeństwo',
        legalBasis: 'Art. 27 ust. 1 i 1a ustawy Prawo o ruchu drogowym',
        aiInstructorExplanation:
            'Kierujący pojazdem skręcający w drogę poprzeczną jest obowiązany ustąpić pierwszeństwa rowerzyście jadącemu na wprost po jezdni, pasie ruchu dla rowerów lub drodze dla rowerów.',
        instructorLectureTip:
            'Warto podkreślić: obowiązek dotyczy zarówno jazdy po przejeździe P-11, jak i pasie dla rowerów wzdłuż jezdni.',
        relatedSignCodes: const <String>['D-6b', 'C-13', 'P-11'],
      ),
      OskTopFailedQuestion(
        rank: 9,
        officialCode: 'PYT-B-1725',
        category: 'B',
        points: 2,
        topicNumber: 11,
        topicName: 'Zatrzymanie i postój',
        errorRatePercent: 31,
        wrongAttemptsCount: 9 * scale,
        questionText:
            'W jakiej minimalnej odległości przed znakiem drogowym wolno zatrzymać samochód osobowy, jeśli pojazd zasłoniłby ten znak innym uczestnikom ruchu?',
        correctAnswer: 'Minimum 10 metrów przed znakiem lub sygnałem',
        legalBasis: 'Art. 49 ust. 1 pkt 4 ustawy Prawo o ruchu drogowym',
        aiInstructorExplanation:
            'Zabrania się zatrzymania pojazdu w odległości mniejszej niż 10 m od przedniej strony znaku lub sygnału drogowego, jeżeli zostałyby one zasłonięte przez pojazd.',
        instructorLectureTip:
            'Zestaw wszystkie odległości „10 m” i „15 m” na jednej tablicy: przejście 10 m, skrzyżowanie 10 m, znak 10 m, przystanek 15 m.',
        relatedSignCodes: const <String>['B-36', 'D-15', 'D-18'],
      ),
      OskTopFailedQuestion(
        rank: 10,
        officialCode: 'PYT-B-2901',
        category: 'B',
        points: 1,
        topicNumber: 20,
        topicName: 'Postępowanie w razie wypadku i awarii',
        errorRatePercent: 28,
        wrongAttemptsCount: 8 * scale,
        questionText:
            'Twój pojazd uległ awarii na drodze twardej poza obszarem zabudowanym. W jakiej odległości za pojazdem należy ustawić trójkąt ostrzegawczy?',
        correctAnswer: 'Od 30 do 50 metrów za pojazdem',
        legalBasis: 'Art. 50 ust. 2 pkt 2 lit. b ustawy Prawo o ruchu drogowym',
        aiInstructorExplanation:
            'Poza obszarem zabudowanym (z wyjątkiem autostrad i dróg ekspresowych, gdzie obowiązuje 100 m) trójkąt ostrzegawczy ustawia się w odległości 30–50 m za pojazdem oraz włącza światła awaryjne.',
        instructorLectureTip:
            'Prosta reguła 0 – 30/50 – 100: miasto (za pojazdem), poza miastem (30–50 m), S/A (100 m).',
        relatedSignCodes: const <String>['A-30', 'D-9', 'D-42'],
      ),
    ];
  }

  void _handleOpenClassroomBoard(SchoolTopicWeaknessEntry entry) {
    if (widget.onOpenClassroomBoard != null) {
      widget.onOpenClassroomBoard!(entry);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ClassroomBoardScreen(
          initialCodes: entry.recommendedSignCodes,
        ),
      ),
    );
  }

  void _handleOpenBoardCodes(List<String> codes) {
    if (codes.isEmpty) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ClassroomBoardScreen(
          initialCodes: codes,
        ),
      ),
    );
  }

  void _handleSendRevisionPacket(SchoolTopicWeaknessEntry entry) {
    final int activeCount = widget.adminState.students
        .where((OskAdminStudentRecord s) => !s.isTheoryPassed)
        .length;
    final int recipients = activeCount > 0
        ? activeCount
        : widget.adminState.students.length;

    setState(() {
      _sentPacketTopics.add(entry.topicNumber);
    });

    if (widget.onSendRevisionPacket != null) {
      widget.onSendRevisionPacket!(entry, recipients);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Wysłano pakiet powtórkowy „${entry.title}” do $recipients aktywnych kursantów szkoły ${widget.adminState.school.schoolName}.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final OskStarostwoSimulationResult sim = _computeSimulation();
    final List<SchoolTopicWeaknessEntry> heatmapEntries =
        _buildHeatmapEntries();
    final List<OskTopFailedQuestion> topQuestions = _buildTop10Questions();

    return Column(
      key: const Key('osk_admin_pass_rate_analytics_view'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildHeaderBanner(colors, sim),
        const SizedBox(height: 18),
        _StarostwoRankingSimulatorCard(
          schoolName: widget.adminState.school.schoolName,
          wordCenterName: widget.adminState.school.wordCenterName,
          simulation: sim,
          mandatoryGateEnabled: _mandatoryGateEnabled,
          internalExamPassThreshold: _internalExamPassThreshold,
          reduceMotion: reduceMotion,
          onToggleGate: (bool value) {
            setState(() => _mandatoryGateEnabled = value);
          },
          onThresholdChanged: (int threshold) {
            setState(() => _internalExamPassThreshold = threshold);
          },
        ),
        const SizedBox(height: 20),
        SchoolWeaknessHeatmap(
          entries: heatmapEntries,
          sortMode: _sortMode,
          searchController: _searchController,
          sentPacketTopics: _sentPacketTopics,
          activeStudentsCount: widget.adminState.students
              .where((OskAdminStudentRecord s) => !s.isTheoryPassed)
              .length,
          onSortChanged: (SchoolHeatmapSortMode mode) {
            setState(() => _sortMode = mode);
          },
          onSearchChanged: (String query) {
            setState(() => _heatmapFilterQuery = query);
          },
          onOpenClassroomBoard: _handleOpenClassroomBoard,
          onSendRevisionPacket: _handleSendRevisionPacket,
        ),
        const SizedBox(height: 20),
        _TopFailedQuestionsSection(
          schoolName: widget.adminState.school.schoolName,
          questions: topQuestions,
          expandedRank: _expandedAiQuestionRank,
          reduceMotion: reduceMotion,
          onToggleAiExplanation: (int rank) {
            setState(() {
              _expandedAiQuestionRank =
                  _expandedAiQuestionRank == rank ? null : rank;
            });
          },
          onOpenRelatedSignsOnBoard: _handleOpenBoardCodes,
        ),
      ],
    );
  }

  Widget _buildHeaderBanner(
    AppColorExtension colors,
    OskStarostwoSimulationResult sim,
  ) {
    final int stuckModule7 = widget.adminState.students
        .where(
          (OskAdminStudentRecord s) =>
              s.completedModules == 7 && !s.isTheoryPassed,
        )
        .length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Analityka Zdawalności OSK & Mapa Cieplna Błędów Kursantów',
                style: AppTypography.headlineSmall.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.adminState.school.schoolName} • Ośrodek egzaminacyjny: ${widget.adminState.school.wordCenterName} • ${widget.adminState.students.length} kursantów w analizie',
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Wąskie gardło: Moduł 7 (Piesi i UTO) — $stuckModule7 kursantów',
                style: AppTypography.labelMedium.copyWith(
                  color: colors.warning,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: colors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: colors.success.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.trending_up_rounded, color: colors.success, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Prognoza WORD: ${sim.predictedWordPassRatePercent}% (${sim.passRateDeltaPercent >= 0 ? '+' : ''}${sim.passRateDeltaPercent} p.p.)',
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.success,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Sekcja 1: Symulator Pozycji Szkoły w Rankingu Zdawalności Starostwa.
class _StarostwoRankingSimulatorCard extends StatelessWidget {
  final String schoolName;
  final String wordCenterName;
  final OskStarostwoSimulationResult simulation;
  final bool mandatoryGateEnabled;
  final int internalExamPassThreshold;
  final bool reduceMotion;
  final ValueChanged<bool> onToggleGate;
  final ValueChanged<int> onThresholdChanged;

  const _StarostwoRankingSimulatorCard({
    required this.schoolName,
    required this.wordCenterName,
    required this.simulation,
    required this.mandatoryGateEnabled,
    required this.internalExamPassThreshold,
    required this.reduceMotion,
    required this.onToggleGate,
    required this.onThresholdChanged,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final Duration animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    return Container(
      key: const Key('osk_starostwo_simulator_card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.leaderboard_rounded,
                  color: colors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Symulator Pozycji Szkoły w Rankingu Zdawalności Starostwa',
                      style: AppTypography.titleLarge.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      'Porównanie pierwszego podejścia kursantów $schoolName z wynikiem w $wordCenterName (średnia krajowa ~${simulation.nationalAveragePassRatePercent}%).',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.border),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Switch(
                      key: const Key('osk_analytics_gate_switch'),
                      value: mandatoryGateEnabled,
                      onChanged: onToggleGate,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Obowiązkowa bramka: „Top 100 Pułapek WORD + Egzamin Wewnętrzny $internalExamPassThreshold/74”',
                            style: AppTypography.labelLarge.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          Text(
                            mandatoryGateEnabled
                                ? 'Aktywna: kursant otrzymuje Przepustkę do Auta dopiero po zdaniu egzaminu wewnętrznego.'
                                : 'Wyłączona: kursanci podchodzą do WORD bez weryfikacji pułapek egzaminacyjnych.',
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: <int>[68, 70].map((int threshold) {
                    final bool selected = internalExamPassThreshold == threshold;
                    return ChoiceChip(
                      key: Key('osk_analytics_threshold_$threshold'),
                      label: Text('Próg $threshold/74 pkt'),
                      selected: selected,
                      onSelected: mandatoryGateEnabled
                          ? (_) => onThresholdChanged(threshold)
                          : null,
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool wide = constraints.maxWidth >= 780;
              final List<Widget> cards = <Widget>[
                _SimulatorKpiTile(
                  label: 'Aktualna zdawalność 1. podejścia (bez bramki)',
                  value: '${simulation.currentFirstAttemptPassRatePercent}%',
                  subtitle:
                      'Średnia krajowa WORD: ~${simulation.nationalAveragePassRatePercent}%',
                  color: colors.warning,
                ),
                _SimulatorKpiTile(
                  valueKey: const Key('osk_analytics_predicted_pass_rate_value'),
                  label: 'Przewidywana zdawalność w $wordCenterName',
                  value: '${simulation.predictedWordPassRatePercent}%',
                  subtitle: mandatoryGateEnabled
                      ? '+${simulation.passRateDeltaPercent} p.p. dzięki bramce OSK'
                      : 'Włącz bramkę, aby podnieść wynik >86%',
                  color: mandatoryGateEnabled ? colors.success : colors.error,
                ),
                _SimulatorKpiTile(
                  label: 'Pozycja w Rankingu Starostwa',
                  value:
                      '#${simulation.simulatedRank} / ${simulation.totalSchoolsInDistrict} OSK',
                  subtitle: simulation.rankGain > 0
                      ? 'Awans o ${simulation.rankGain} miejsc (z #${simulation.rankWithoutGate})'
                      : 'Bramka wyłączona — pozycja bazowa',
                  color: colors.primary,
                ),
                _SimulatorKpiTile(
                  label: 'Kursanci spełniający bramkę teraz',
                  value: '${simulation.eligibleStudentsCount} os.',
                  subtitle: 'Gotowi do egzaminu państwowego',
                  color: colors.secondary,
                ),
              ];

              if (wide) {
                return Row(
                  children: cards
                      .map((Widget c) => Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: c,
                            ),
                          ))
                      .toList(),
                );
              }
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: cards,
              );
            },
          ),
          const SizedBox(height: 16),
          _PassRateBarRow(
            label: 'Średnia krajowa WORD',
            percent: simulation.nationalAveragePassRatePercent,
            color: colors.textSecondary,
            duration: animDuration,
          ),
          const SizedBox(height: 8),
          _PassRateBarRow(
            label: '$schoolName (bez bramki)',
            percent: simulation.currentFirstAttemptPassRatePercent,
            color: colors.warning,
            duration: animDuration,
          ),
          const SizedBox(height: 8),
          _PassRateBarRow(
            label: '$schoolName (symulacja z bramką)',
            percent: simulation.predictedWordPassRatePercent,
            color: mandatoryGateEnabled ? colors.success : colors.error,
            duration: animDuration,
          ),
        ],
      ),
    );
  }
}

class _SimulatorKpiTile extends StatelessWidget {
  final Key? valueKey;
  final String label;
  final String value;
  final String subtitle;
  final Color color;

  const _SimulatorKpiTile({
    this.valueKey,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    return Container(
      constraints: const BoxConstraints(minWidth: 180),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            key: valueKey,
            style: AppTypography.headlineSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppTypography.labelSmall.copyWith(
              color: colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PassRateBarRow extends StatelessWidget {
  final String label;
  final int percent;
  final Color color;
  final Duration duration;

  const _PassRateBarRow({
    required this.label,
    required this.percent,
    required this.color,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final double factor = (percent / 100).clamp(0.0, 1.0);
    return Row(
      children: <Widget>[
        SizedBox(
          width: 220,
          child: Text(
            label,
            style: AppTypography.bodySmall.copyWith(color: colors.textPrimary),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 12,
              color: colors.surfaceElevated,
              alignment: Alignment.centerLeft,
              child: AnimatedFractionallySizedBox(
                duration: duration,
                curve: Curves.easeOutCubic,
                widthFactor: factor,
                child: Container(color: color),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 44,
          child: Text(
            '$percent%',
            textAlign: TextAlign.right,
            style: AppTypography.labelLarge.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// Sekcja 2: Mapa Cieplna 22 Działów Tematycznych w Szkole (`SchoolWeaknessHeatmap`).
class SchoolWeaknessHeatmap extends StatelessWidget {
  final List<SchoolTopicWeaknessEntry> entries;
  final SchoolHeatmapSortMode sortMode;
  final TextEditingController searchController;
  final Set<int> sentPacketTopics;
  final int activeStudentsCount;
  final ValueChanged<SchoolHeatmapSortMode> onSortChanged;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<SchoolTopicWeaknessEntry> onOpenClassroomBoard;
  final ValueChanged<SchoolTopicWeaknessEntry> onSendRevisionPacket;

  const SchoolWeaknessHeatmap({
    super.key,
    required this.entries,
    required this.sortMode,
    required this.searchController,
    required this.sentPacketTopics,
    required this.activeStudentsCount,
    required this.onSortChanged,
    required this.onSearchChanged,
    required this.onOpenClassroomBoard,
    required this.onSendRevisionPacket,
  });

  Color _heatColor(AppColorExtension colors, int errorRatePercent) {
    if (errorRatePercent >= 25) {
      return colors.error;
    }
    if (errorRatePercent >= 15) {
      return colors.warning;
    }
    return colors.success;
  }

  String _heatLevelLabel(int errorRatePercent) {
    if (errorRatePercent >= 25) {
      return 'Krytyczny';
    }
    if (errorRatePercent >= 15) {
      return 'Podwyższony';
    }
    return 'Opanowany';
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;

    return Container(
      key: const Key('school_weakness_heatmap'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Mapa Cieplna 22 Działów Tematycznych w Szkole',
                    style: AppTypography.titleLarge.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  Text(
                    'Wykaz błędów kursantów w bieżącym miesiącu — otwórz temat na rzutniku 16:9 lub wyślij pakiet powtórkowy.',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  SizedBox(
                    width: 240,
                    child: TextField(
                      key: const Key('osk_heatmap_search_field'),
                      controller: searchController,
                      onChanged: onSearchChanged,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Filtruj dział lub znak (np. B-35)...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 18),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  ...SchoolHeatmapSortMode.values.map(
                    (SchoolHeatmapSortMode mode) => ChoiceChip(
                      key: Key('osk_heatmap_sort_${mode.name}'),
                      label: Text(mode.label),
                      selected: sortMode == mode,
                      onSelected: (_) => onSortChanged(mode),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Brak działów pasujących do podanego filtra.',
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            )
          else
            Column(
              children: List<Widget>.generate(entries.length, (int idx) {
                final SchoolTopicWeaknessEntry entry = entries[idx];
                final Color heat = _heatColor(colors, entry.errorRatePercent);
                final bool packetSent =
                    sentPacketTopics.contains(entry.topicNumber);

                return Container(
                  key: Key('osk_heatmap_topic_${entry.topicNumber}'),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: heat.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: heat.withValues(alpha: 0.28)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: heat.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${entry.topicNumber}',
                              style: AppTypography.labelLarge.copyWith(
                                color: heat,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '${idx + 1}. ${entry.title}',
                                  style: AppTypography.titleSmall.copyWith(
                                    color: colors.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${entry.mistakesCountThisMonth} błędów / ${entry.totalAnswersThisMonth} odpowiedzi w tym miesiącu • Pułapka: ${entry.sampleTrapNote}',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: heat.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${entry.errorRatePercent}% błędów • ${_heatLevelLabel(entry.errorRatePercent)}',
                              style: AppTypography.labelMedium.copyWith(
                                color: heat,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: <Widget>[
                          OutlinedButton.icon(
                            key: Key(
                              'osk_heatmap_board_btn_${entry.topicNumber}',
                            ),
                            onPressed: () => onOpenClassroomBoard(entry),
                            icon: const Icon(Icons.cast_for_education_rounded,
                                size: 18),
                            label: const Text(
                              '📽️ Otwórz ten temat na Tablicy Wykładowcy 16:9',
                            ),
                          ),
                          FilledButton.tonalIcon(
                            key: Key(
                              'osk_heatmap_send_packet_btn_${entry.topicNumber}',
                            ),
                            onPressed: () => onSendRevisionPacket(entry),
                            icon: Icon(
                              packetSent
                                  ? Icons.check_circle_rounded
                                  : Icons.send_rounded,
                              size: 18,
                            ),
                            label: Text(
                              packetSent
                                  ? '✓ Wysłano pakiet ($activeStudentsCount kursantów)'
                                  : '📨 Wyślij wszystkim aktywnym kursantom pakiet powtórkowy z tego działu',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }
}

/// Sekcja 3: Top 10 Pytań, na których najczęściej wykładają się kursanci tej szkoły.
class _TopFailedQuestionsSection extends StatelessWidget {
  final String schoolName;
  final List<OskTopFailedQuestion> questions;
  final int? expandedRank;
  final bool reduceMotion;
  final ValueChanged<int> onToggleAiExplanation;
  final ValueChanged<List<String>> onOpenRelatedSignsOnBoard;

  const _TopFailedQuestionsSection({
    required this.schoolName,
    required this.questions,
    required this.expandedRank,
    required this.reduceMotion,
    required this.onToggleAiExplanation,
    required this.onOpenRelatedSignsOnBoard,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final Duration duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 180);

    return Container(
      key: const Key('osk_top_10_failed_questions'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Top 10 Pytań z bazy Ministerstwa, na których najczęściej wykładają się kursanci $schoolName',
            style: AppTypography.titleLarge.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Kliknij „Wyjaśnienie AI Instruktora”, aby zobaczyć podstawę prawną PoRD 2026 oraz wskazówkę dydaktyczną na wykład.',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          ...questions.map((OskTopFailedQuestion q) {
            final bool expanded = expandedRank == q.rank;
            return Container(
              key: Key('osk_top_question_card_${q.rank}'),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: expanded
                      ? colors.primary.withValues(alpha: 0.45)
                      : colors.border,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.error.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '#${q.rank} • ${q.errorRatePercent}% błędów (${q.wrongAttemptsCount} pomyłek)',
                          style: AppTypography.labelMedium.copyWith(
                            color: colors.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '${q.officialCode} • Kat. ${q.category} • ${q.points} pkt • Dział ${q.topicNumber}: ${q.topicName}',
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    q.questionText,
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Poprawna odpowiedź: ${q.correctAnswer}',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: <Widget>[
                      FilledButton.tonalIcon(
                        key: Key('osk_top_question_ai_btn_${q.rank}'),
                        onPressed: () => onToggleAiExplanation(q.rank),
                        icon: Icon(
                          expanded
                              ? Icons.expand_less_rounded
                              : Icons.auto_awesome_rounded,
                          size: 18,
                        ),
                        label: Text(
                          expanded
                              ? 'Ukryj wyjaśnienie AI Instruktora'
                              : '✨ Wyjaśnienie AI Instruktora',
                        ),
                      ),
                      if (q.relatedSignCodes.isNotEmpty)
                        OutlinedButton.icon(
                          key: Key('osk_top_question_board_btn_${q.rank}'),
                          onPressed: () =>
                              onOpenRelatedSignsOnBoard(q.relatedSignCodes),
                          icon: const Icon(Icons.cast_for_education_rounded,
                              size: 18),
                          label: Text(
                            'Tablica 16:9 (${q.relatedSignCodes.join(', ')})',
                          ),
                        ),
                    ],
                  ),
                  AnimatedCrossFade(
                    duration: duration,
                    crossFadeState: expanded
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    firstChild: const SizedBox.shrink(),
                    secondChild: Container(
                      key: Key('osk_top_question_ai_panel_${q.rank}'),
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colors.primary.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Podstawa prawna: ${q.legalBasis}',
                            style: AppTypography.labelLarge.copyWith(
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            q.aiInstructorExplanation,
                            style: AppTypography.bodyMedium.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Wskazówka dla wykładowcy: ${q.instructorLectureTip}',
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.textSecondary,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

@immutable
class _RawTopicSeed {
  final int number;
  final String title;
  final int baseError;
  final List<String> codes;
  final String trap;

  const _RawTopicSeed({
    required this.number,
    required this.title,
    required this.baseError,
    required this.codes,
    required this.trap,
  });
}
