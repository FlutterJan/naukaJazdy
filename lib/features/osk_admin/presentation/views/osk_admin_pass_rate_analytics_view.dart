import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/knowledge/services/legal_article_citation_resolver.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/signs/classroom_board_screen.dart';
import 'package:nauka_jazdy/features/signs/services/question_sign_linker_service.dart';

/// Zagregowane statystyki błędów dla pojedynczego działu tematycznego (1..22)
/// pochodzące z dokumentu `schools/{schoolId}/analytics/summary`.
@immutable
class OskModuleWeaknessStat {
  final int moduleId;
  final double errorRatePercent;
  final int wrongCount;
  final int samplesCount;
  final double? averageQuizScorePercent;

  const OskModuleWeaknessStat({
    required this.moduleId,
    required this.errorRatePercent,
    required this.wrongCount,
    required this.samplesCount,
    this.averageQuizScorePercent,
  });

  factory OskModuleWeaknessStat.fromMap(
    int moduleId,
    Map<String, dynamic> map,
  ) {
    return OskModuleWeaknessStat(
      moduleId: (map['moduleId'] as num?)?.toInt() ?? moduleId,
      errorRatePercent:
          ((map['errorRatePercent'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 100.0),
      wrongCount: ((map['wrongCount'] as num?)?.toInt() ?? 0).clamp(0, 1000000),
      samplesCount:
          ((map['samplesCount'] as num?)?.toInt() ?? 0).clamp(0, 1000000),
      averageQuizScorePercent:
          (map['averageQuizScorePercent'] as num?)?.toDouble(),
    );
  }
}

/// Zagregowane statystyki pojedynczego najtrudniejszego pytania z `analytics/summary`.
@immutable
class OskHardestQuestionStat {
  final String questionId;
  final String officialQuestionNumber;
  final int? moduleId;
  final int wrongCount;
  final int attemptsCount;
  final double errorRatePercent;

  const OskHardestQuestionStat({
    required this.questionId,
    this.officialQuestionNumber = '',
    this.moduleId,
    required this.wrongCount,
    required this.attemptsCount,
    required this.errorRatePercent,
  });

  factory OskHardestQuestionStat.fromMap(Map<String, dynamic> map) {
    return OskHardestQuestionStat(
      questionId: (map['questionId'] ?? '').toString().trim(),
      officialQuestionNumber:
          (map['officialQuestionNumber'] ?? '').toString().trim(),
      moduleId: (map['moduleId'] as num?)?.toInt(),
      wrongCount: ((map['wrongCount'] as num?)?.toInt() ?? 0).clamp(0, 1000000),
      attemptsCount:
          ((map['attemptsCount'] as num?)?.toInt() ?? 0).clamp(0, 1000000),
      errorRatePercent:
          ((map['errorRatePercent'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 100.0),
    );
  }
}

/// Model dokumentu `schools/{schoolId}/analytics/summary` wyliczanego przez Cloud Functions.
@immutable
class OskSchoolAnalyticsSummary {
  final String schoolId;
  final int totalStudents;
  final int activeStudents;
  final int totalProtocolsCount;
  final int passedProtocolsCount;
  final double schoolPassRatePercent;
  final double averageExamScore;
  final Map<int, OskModuleWeaknessStat> weaknessByModule;
  final List<OskHardestQuestionStat> hardestQuestions;
  final DateTime? updatedAt;

  const OskSchoolAnalyticsSummary({
    this.schoolId = '',
    this.totalStudents = 0,
    this.activeStudents = 0,
    this.totalProtocolsCount = 0,
    this.passedProtocolsCount = 0,
    this.schoolPassRatePercent = 0.0,
    this.averageExamScore = 0.0,
    this.weaknessByModule = const <int, OskModuleWeaknessStat>{},
    this.hardestQuestions = const <OskHardestQuestionStat>[],
    this.updatedAt,
  });

  bool get hasExamOrQuizData =>
      totalProtocolsCount > 0 ||
      weaknessByModule.values.any(
        (OskModuleWeaknessStat stat) => stat.samplesCount > 0,
      ) ||
      hardestQuestions.isNotEmpty;

  factory OskSchoolAnalyticsSummary.fromFirestoreMap(
    Map<String, dynamic> data,
  ) {
    final Map<int, OskModuleWeaknessStat> parsedWeakness =
        <int, OskModuleWeaknessStat>{};
    final Object? rawWeakness = data['weaknessByModule'];
    if (rawWeakness is Map) {
      rawWeakness.forEach((Object? key, Object? value) {
        final int? moduleId = int.tryParse(key?.toString() ?? '');
        if (moduleId == null || moduleId < 1 || moduleId > 22) return;
        if (value is Map) {
          final Map<String, dynamic> typed = Map<String, dynamic>.from(
            value.map((Object? k, Object? v) => MapEntry(k.toString(), v)),
          );
          parsedWeakness[moduleId] =
              OskModuleWeaknessStat.fromMap(moduleId, typed);
        }
      });
    }

    final List<OskHardestQuestionStat> parsedHardest =
        <OskHardestQuestionStat>[];
    final Object? rawHardest = data['hardestQuestions'];
    if (rawHardest is List) {
      for (final Object? item in rawHardest) {
        if (item is Map) {
          final Map<String, dynamic> typed = Map<String, dynamic>.from(
            item.map((Object? k, Object? v) => MapEntry(k.toString(), v)),
          );
          final OskHardestQuestionStat stat =
              OskHardestQuestionStat.fromMap(typed);
          if (stat.questionId.isNotEmpty) {
            parsedHardest.add(stat);
          }
        }
      }
    }

    final Object? updatedRaw = data['updatedAt'];
    DateTime? updatedAt;
    if (updatedRaw is Timestamp) {
      updatedAt = updatedRaw.toDate();
    } else if (updatedRaw is DateTime) {
      updatedAt = updatedRaw;
    } else if (updatedRaw is String) {
      updatedAt = DateTime.tryParse(updatedRaw);
    }

    return OskSchoolAnalyticsSummary(
      schoolId: (data['schoolId'] as String?)?.trim() ?? '',
      totalStudents:
          ((data['totalStudents'] as num?)?.toInt() ?? 0).clamp(0, 1000000),
      activeStudents:
          ((data['activeStudents'] as num?)?.toInt() ?? 0).clamp(0, 1000000),
      totalProtocolsCount:
          ((data['totalProtocolsCount'] as num?)?.toInt() ?? 0).clamp(0, 1000000),
      passedProtocolsCount:
          ((data['passedProtocolsCount'] as num?)?.toInt() ?? 0)
              .clamp(0, 1000000),
      schoolPassRatePercent:
          ((data['schoolPassRatePercent'] as num?)?.toDouble() ?? 0.0)
              .clamp(0.0, 100.0),
      averageExamScore:
          ((data['averageExamScore'] as num?)?.toDouble() ?? 0.0)
              .clamp(0.0, 74.0),
      weaknessByModule: Map<int, OskModuleWeaknessStat>.unmodifiable(
        parsedWeakness,
      ),
      hardestQuestions: List<OskHardestQuestionStat>.unmodifiable(parsedHardest),
      updatedAt: updatedAt,
    );
  }
}

/// Bramka real-time odczytująca dokument `schools/{schoolId}/analytics/summary`.
abstract interface class OskSchoolAnalyticsGateway {
  Stream<OskSchoolAnalyticsSummary?> watchAnalyticsSummary(String schoolId);
}

/// Produkcyjna implementacja [OskSchoolAnalyticsGateway] czytająca Cloud Firestore.
class FirestoreOskSchoolAnalyticsGateway implements OskSchoolAnalyticsGateway {
  final FirebaseFirestore? _injectedFirestore;

  FirestoreOskSchoolAnalyticsGateway({FirebaseFirestore? firestore})
      : _injectedFirestore = firestore;

  FirebaseFirestore? _resolveFirestore() {
    if (_injectedFirestore != null) {
      return _injectedFirestore;
    }
    if (!FirebaseBootstrap.isAvailable) {
      return null;
    }
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<OskSchoolAnalyticsSummary?> watchAnalyticsSummary(String schoolId) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = schoolId.trim().replaceAll('/', '_');
    if (firestore == null || cleanSchoolId.isEmpty) {
      return Stream<OskSchoolAnalyticsSummary?>.value(null);
    }
    return firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('analytics')
        .doc('summary')
        .snapshots()
        .map((DocumentSnapshot<Map<String, dynamic>> snap) {
      if (!snap.exists || snap.data() == null) {
        return null;
      }
      return OskSchoolAnalyticsSummary.fromFirestoreMap(snap.data()!);
    });
  }
}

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
  final OskSchoolAnalyticsSummary? analyticsSummaryOverride;
  final OskSchoolAnalyticsGateway? analyticsGateway;
  final void Function(SchoolTopicWeaknessEntry entry)? onOpenClassroomBoard;
  final void Function(SchoolTopicWeaknessEntry entry, int recipientCount)?
      onSendRevisionPacket;

  const OskAdminPassRateAnalyticsView({
    super.key,
    required this.adminState,
    this.analyticsSummaryOverride,
    this.analyticsGateway,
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

  StreamSubscription<OskSchoolAnalyticsSummary?>? _summarySubscription;
  OskSchoolAnalyticsSummary? _summary;
  bool _isLoadingSummary = false;

  String get _resolvedSchoolId {
    final String? branch = widget.adminState.activeBranchId?.trim();
    if (branch != null && branch.isNotEmpty) {
      return branch;
    }
    return widget.adminState.school.schoolCode.trim();
  }

  @override
  void initState() {
    super.initState();
    _subscribeToSummary();
  }

  @override
  void didUpdateWidget(covariant OskAdminPassRateAnalyticsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final String prevSchool = oldWidget.adminState.activeBranchId?.trim().isNotEmpty == true
        ? oldWidget.adminState.activeBranchId!.trim()
        : oldWidget.adminState.school.schoolCode.trim();
    if (oldWidget.analyticsSummaryOverride != widget.analyticsSummaryOverride ||
        oldWidget.analyticsGateway != widget.analyticsGateway ||
        prevSchool != _resolvedSchoolId ||
        oldWidget.adminState.isDemoMode != widget.adminState.isDemoMode ||
        oldWidget.adminState.isDemoSession != widget.adminState.isDemoSession) {
      _subscribeToSummary();
    }
  }

  void _subscribeToSummary() {
    _summarySubscription?.cancel();
    _summarySubscription = null;

    if (widget.analyticsSummaryOverride != null) {
      _summary = widget.analyticsSummaryOverride;
      _isLoadingSummary = false;
      return;
    }

    final OskSchoolAnalyticsGateway? gateway = widget.analyticsGateway ??
        ((FirebaseBootstrap.isAvailable &&
                !widget.adminState.isDemoMode &&
                !widget.adminState.isDemoSession)
            ? FirestoreOskSchoolAnalyticsGateway()
            : null);

    final String schoolId = _resolvedSchoolId;
    if (gateway == null || schoolId.isEmpty) {
      _summary = null;
      _isLoadingSummary = false;
      return;
    }

    _isLoadingSummary = true;
    _summarySubscription = gateway.watchAnalyticsSummary(schoolId).listen(
      (OskSchoolAnalyticsSummary? summary) {
        if (!mounted) return;
        setState(() {
          _summary = summary;
          _isLoadingSummary = false;
        });
      },
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.instance.info(
          'OskAnalytics',
          'Błąd odczytu analytics/summary dla $schoolId: $error',
        );
        if (!mounted) return;
        setState(() {
          _summary = null;
          _isLoadingSummary = false;
        });
      },
    );
  }

  @override
  void dispose() {
    _summarySubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  OskStarostwoSimulationResult _computeSimulation(
    OskSchoolAnalyticsSummary summary,
  ) {
    final List<OskAdminStudentRecord> students = widget.adminState.students;
    final int baselineWithoutGate;
    if (summary.totalProtocolsCount > 0) {
      baselineWithoutGate = summary.schoolPassRatePercent.round().clamp(0, 100);
    } else {
      final List<OskModuleWeaknessStat> activeStats = summary
          .weaknessByModule.values
          .where((OskModuleWeaknessStat stat) => stat.samplesCount > 0)
          .toList(growable: false);
      if (activeStats.isNotEmpty) {
        final double avgError = activeStats.fold<double>(
              0.0,
              (double sum, OskModuleWeaknessStat s) => sum + s.errorRatePercent,
            ) /
            activeStats.length;
        baselineWithoutGate = (100 - avgError).round().clamp(0, 100);
      } else {
        baselineWithoutGate = 0;
      }
    }

    const int nationalAvg = 52;
    const int totalSchools = 38;

    final int predictedRate;
    if (!_mandatoryGateEnabled) {
      predictedRate = baselineWithoutGate;
    } else if (_internalExamPassThreshold >= 70) {
      predictedRate = math.min(
        98,
        math.max(baselineWithoutGate + 1, baselineWithoutGate + 34),
      );
    } else {
      predictedRate = math.min(
        93,
        math.max(baselineWithoutGate, baselineWithoutGate + 29),
      );
    }

    final int rankWithoutGate =
        ((100 - baselineWithoutGate) / 3.2).round().clamp(1, totalSchools);
    final int simulatedRank = _mandatoryGateEnabled
        ? ((100 - predictedRate) / 3.2).round().clamp(1, rankWithoutGate)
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

  List<SchoolTopicWeaknessEntry> _buildHeatmapEntries(
    OskSchoolAnalyticsSummary summary,
  ) {
    const List<OskModule> modules = OskCourseCurriculumCatalog.allModules;
    final List<SchoolTopicWeaknessEntry> entries = modules.map((OskModule mod) {
      final OskModuleWeaknessStat? stat =
          summary.weaknessByModule[mod.moduleNumber];
      final int errorRate = stat?.errorRatePercent.round().clamp(0, 100) ?? 0;
      final int mistakes = stat?.wrongCount ?? 0;
      final int answers = stat?.samplesCount ?? 0;

      final Set<String> signCodes = <String>{};
      String? trapNote;
      for (final OskLessonSlide slide in mod.slides) {
        for (final String code in slide.relatedSignCodes) {
          if (code.trim().isNotEmpty) {
            signCodes.add(code.trim());
          }
        }
        if (trapNote == null && slide.wordTrapWarningPl.trim().isNotEmpty) {
          trapNote = slide.wordTrapWarningPl.trim();
        }
      }

      return SchoolTopicWeaknessEntry(
        topicNumber: mod.moduleNumber,
        title: mod.titlePl,
        errorRatePercent: errorRate,
        mistakesCountThisMonth: mistakes,
        totalAnswersThisMonth: answers,
        recommendedSignCodes: signCodes.toList(growable: false),
        sampleTrapNote: trapNote ?? mod.subtitlePl,
      );
    }).toList();

    if (_sortMode == SchoolHeatmapSortMode.highestErrorRate) {
      entries.sort((SchoolTopicWeaknessEntry a, SchoolTopicWeaknessEntry b) {
        final int cmp = b.errorRatePercent.compareTo(a.errorRatePercent);
        if (cmp != 0) return cmp;
        final int mistakesCmp =
            b.mistakesCountThisMonth.compareTo(a.mistakesCountThisMonth);
        return mistakesCmp != 0
            ? mistakesCmp
            : a.topicNumber.compareTo(b.topicNumber);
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

  List<OskTopFailedQuestion> _buildTop10Questions(
    OskSchoolAnalyticsSummary summary,
  ) {
    final QuestionRepository repo = QuestionRepository.instance;
    final Map<int, OskModule> moduleByNumber = <int, OskModule>{
      for (final OskModule mod in OskCourseCurriculumCatalog.allModules)
        mod.moduleNumber: mod,
    };

    final List<OskTopFailedQuestion> result = <OskTopFailedQuestion>[];
    final List<OskHardestQuestionStat> stats =
        summary.hardestQuestions.take(10).toList(growable: false);

    for (int i = 0; i < stats.length; i++) {
      final OskHardestQuestionStat stat = stats[i];
      QuestionModel? question;
      if (repo.isInitialized) {
        final int? numericId = int.tryParse(stat.questionId);
        if (numericId != null) {
          question = repo.getQuestionById(numericId);
        }
        if (question == null && stat.officialQuestionNumber.isNotEmpty) {
          final int? officialNum = int.tryParse(
            stat.officialQuestionNumber.replaceAll(RegExp(r'[^0-9]'), ''),
          );
          if (officialNum != null) {
            question = repo.getByOfficialQuestionNumber(officialNum);
          }
        }
      }

      int topicNumber = stat.moduleId ?? 1;
      if (stat.moduleId == null && question != null) {
        final int catIdx = QuestionRepository.canonicalThematicCategories
            .indexOf(question.thematicCategory);
        if (catIdx >= 0) {
          topicNumber = catIdx + 1;
        }
      }
      final String topicName = moduleByNumber[topicNumber]?.titlePl ??
          question?.thematicCategory ??
          'Dział $topicNumber';

      final String code = stat.officialQuestionNumber.isNotEmpty
          ? stat.officialQuestionNumber
          : (question != null ? 'PYT-${question.id}' : stat.questionId);

      if (question != null) {
        final List<String> signCodes = QuestionSignLinkerService.instance
            .findRelatedSignsForQuestion(question)
            .map((RoadSignModel s) => s.code)
            .toList(growable: false);
        final LegalCitation citation =
            LegalArticleCitationResolver.instance.resolveForQuestion(
          question,
          detectedSignCodes: signCodes,
        );
        final String questionPl = (question.questionText['pl'] ?? '').trim();
        final String answerDisplay = _formatCorrectAnswer(question);
        final String explanation = question.explanationPl.trim().isNotEmpty
            ? question.explanationPl.trim()
            : citation.topicSummary;

        result.add(
          OskTopFailedQuestion(
            rank: i + 1,
            officialCode: code,
            category: question.licenseCategories.isNotEmpty
                ? question.licenseCategories.join('/')
                : 'B',
            points: question.points,
            topicNumber: topicNumber,
            topicName: topicName,
            errorRatePercent: stat.errorRatePercent.round().clamp(0, 100),
            wrongAttemptsCount: stat.wrongCount,
            questionText: questionPl.isNotEmpty
                ? questionPl
                : 'Pytanie egzaminacyjne $code',
            correctAnswer: answerDisplay,
            legalBasis: citation.articleRef,
            aiInstructorExplanation: explanation,
            instructorLectureTip:
                'Omów podstawę prawną (${citation.shortRef}) z grupą podczas wykładu z działu $topicNumber.',
            relatedSignCodes: signCodes,
          ),
        );
      } else {
        result.add(
          OskTopFailedQuestion(
            rank: i + 1,
            officialCode: code,
            category: 'B',
            points: 1,
            topicNumber: topicNumber,
            topicName: topicName,
            errorRatePercent: stat.errorRatePercent.round().clamp(0, 100),
            wrongAttemptsCount: stat.wrongCount,
            questionText: 'Pytanie egzaminacyjne $code (Dział $topicNumber)',
            correctAnswer:
                'Sprawdź w bazie pytań WORD ($code)',
            legalBasis: 'Prawo o ruchu drogowym (PoRD 2026)',
            aiInstructorExplanation:
                'W tej szkole odnotowano ${stat.wrongCount} błędnych odpowiedzi na ${stat.attemptsCount} prób (${stat.errorRatePercent.toStringAsFixed(1)}% błędów).',
            instructorLectureTip:
                'Wyszukaj pytanie $code w bazie pytań i omów je na Tablicy Wykładowcy 16:9.',
            relatedSignCodes: const <String>[],
          ),
        );
      }
    }

    return result;
  }

  static String _formatCorrectAnswer(QuestionModel question) {
    final String raw = question.correctAnswer.trim();
    final List<String> plAnswers = question.answers['pl'] ?? const <String>[];
    final int idx = switch (raw.toUpperCase()) {
      'A' => 0,
      'B' => 1,
      'C' => 2,
      _ => -1,
    };
    if (idx >= 0 && idx < plAnswers.length && plAnswers[idx].trim().isNotEmpty) {
      return '$raw — ${plAnswers[idx].trim()}';
    }
    return raw;
  }

  void _handleOpenClassroomBoard(SchoolTopicWeaknessEntry entry) {
    if (widget.onOpenClassroomBoard != null) {
      widget.onOpenClassroomBoard!(entry);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ClassroomBoardScreen(
          initialCodes:
              entry.recommendedSignCodes.take(4).toList(growable: false),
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
    final OskSchoolAnalyticsSummary? summary = _summary;
    final bool hasData = summary != null && summary.hasExamOrQuizData;

    if (_isLoadingSummary) {
      return Column(
        key: const Key('osk_admin_pass_rate_analytics_view'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildHeaderBanner(colors, summary: null, sim: null),
          const SizedBox(height: 18),
          Container(
            key: const Key('osk_analytics_loading_card'),
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                ),
                const SizedBox(width: 12),
                Text(
                  'Ładowanie statystyk zdawalności szkoły z Firestore...',
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (!hasData) {
      return Column(
        key: const Key('osk_admin_pass_rate_analytics_view'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildHeaderBanner(colors, summary: summary, sim: null),
          const SizedBox(height: 18),
          _AnalyticsEmptyStateCard(
            schoolName: widget.adminState.school.schoolName,
            studentsCount: widget.adminState.students.length,
          ),
        ],
      );
    }

    final OskStarostwoSimulationResult sim = _computeSimulation(summary);
    final List<SchoolTopicWeaknessEntry> heatmapEntries =
        _buildHeatmapEntries(summary);
    final List<OskTopFailedQuestion> topQuestions =
        _buildTop10Questions(summary);

    return Column(
      key: const Key('osk_admin_pass_rate_analytics_view'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildHeaderBanner(colors, summary: summary, sim: sim),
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
    AppColorExtension colors, {
    required OskSchoolAnalyticsSummary? summary,
    required OskStarostwoSimulationResult? sim,
  }) {
    final String schoolName = widget.adminState.school.schoolName.trim().isEmpty
        ? 'Twoja szkoła jazdy OSK'
        : widget.adminState.school.schoolName.trim();
    final String wordCenter =
        widget.adminState.school.wordCenterName.trim().isEmpty
            ? 'WORD'
            : widget.adminState.school.wordCenterName.trim();
    final int analyzedStudents = summary != null && summary.totalStudents > 0
        ? summary.totalStudents
        : widget.adminState.students.length;

    OskModuleWeaknessStat? worstModule;
    if (summary != null) {
      for (final OskModuleWeaknessStat stat in summary.weaknessByModule.values) {
        if (stat.samplesCount <= 0) continue;
        if (worstModule == null ||
            stat.errorRatePercent > worstModule.errorRatePercent) {
          worstModule = stat;
        }
      }
    }

    String bottleneckText;
    if (worstModule != null) {
      final OskModule? mod = OskCourseCurriculumCatalog.allModules
          .cast<OskModule?>()
          .firstWhere(
            (OskModule? m) => m?.moduleNumber == worstModule!.moduleId,
            orElse: () => null,
          );
      final String title = mod?.titlePl ?? 'Dział ${worstModule.moduleId}';
      bottleneckText =
          'Najwyższy odsetek błędów: Moduł ${worstModule.moduleId} ($title) — ${worstModule.errorRatePercent.round()}% błędów';
    } else if (summary != null && summary.totalProtocolsCount > 0) {
      bottleneckText =
          'Przeanalizowano ${summary.totalProtocolsCount} ukończonych egzaminów wewnętrznych OSK';
    } else {
      bottleneckText =
          'Brak zarejestrowanych prób egzaminacyjnych i quizów kursantów';
    }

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
                '$schoolName • Ośrodek egzaminacyjny: $wordCenter • $analyzedStudents kursantów w analizie',
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                bottleneckText,
                style: AppTypography.labelMedium.copyWith(
                  color: worstModule != null ? colors.warning : colors.textSecondary,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: (sim != null ? colors.success : colors.primary)
                  .withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: (sim != null ? colors.success : colors.primary)
                    .withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  sim != null
                      ? Icons.trending_up_rounded
                      : Icons.hourglass_empty_rounded,
                  color: sim != null ? colors.success : colors.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  sim != null
                      ? 'Prognoza WORD: ${sim.predictedWordPassRatePercent}% (${sim.passRateDeltaPercent >= 0 ? '+' : ''}${sim.passRateDeltaPercent} p.p.)'
                      : 'Oczekiwanie na pierwsze próby',
                  style: AppTypography.labelLarge.copyWith(
                    color: sim != null ? colors.success : colors.primary,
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

class _AnalyticsEmptyStateCard extends StatelessWidget {
  final String schoolName;
  final int studentsCount;

  const _AnalyticsEmptyStateCard({
    required this.schoolName,
    required this.studentsCount,
  });

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final String displaySchool =
        schoolName.trim().isEmpty ? 'Twojej szkoły OSK' : schoolName.trim();

    return Container(
      key: const Key('osk_analytics_empty_state'),
      width: double.infinity,
      padding: const EdgeInsets.all(28),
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
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.analytics_outlined,
                  color: colors.primary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Brak jeszcze prób egzaminacyjnych kursantów',
                      style: AppTypography.titleLarge.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Real-time analityka dla $displaySchool ($studentsCount kursantów na liście)',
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
          Text(
            'Symulator rankingu Starostwa, mapa cieplna 22 działów oraz Top 10 najtrudniejszych pytań zasilają się automatycznie z dokumentu serwerowego analytics/summary po ukończeniu przez kursantów testów modułowych lub egzaminów wewnętrznych.',
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Jak uruchomić pierwsze pomiary w szkole:',
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '1. Wygeneruj i przekaż kursantom kody dostępu w zakładce „2. Kody & QR”.\n'
                  '2. Gdy kursanci rozwiążą quizy działowe lub przystąpią do Egzaminu Wewnętrznego OSK, aplikacja zsynchronizuje wyniki z chmurą.\n'
                  '3. Wykresy, mapa cieplna 22 działów oraz lista najczęstszych błędów pojawią się tutaj automatycznie bez odświeżania strony.',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.5,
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
          if (questions.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.border),
              ),
              child: Text(
                'Brak jeszcze zarejestrowanych błędów w pytaniach egzaminacyjnych tej szkoły.',
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            )
          else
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
