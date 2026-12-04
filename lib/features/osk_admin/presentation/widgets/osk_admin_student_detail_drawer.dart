import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/data/osk_course_curriculum_catalog.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_exam_protocol_screen.dart';
import 'package:nauka_jazdy/features/osk/presentation/osk_student_training_card_screen.dart';
import 'package:nauka_jazdy/features/osk/services/osk_instructor_assignments_service.dart';
import 'package:nauka_jazdy/features/osk/widgets/osk_assigned_homework_card.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:nauka_jazdy/features/practical/services/osk_practical_lessons_checklist_service.dart';
import 'package:nauka_jazdy/features/practical/widgets/osk_practical_skills_checklist_card.dart';
import 'package:nauka_jazdy/features/profile/gamification_service.dart';
import 'package:nauka_jazdy/features/profile/services/word_pass_probability_calculator.dart';
import 'package:nauka_jazdy/features/profile/widgets/word_pass_probability_gauge_card.dart';

/// Realne dane postępów kursanta odczytane z Firestore
/// (`students/{studentId}/progress/snapshot` oraz `protocols`).
@immutable
class OskStudentDetailRemoteData {
  final Set<String> completedSlideIds;
  final Set<int> completedModuleIds;
  final Map<int, int> moduleQuizBestScores;
  final Map<int, int> activeStudySecondsPerModule;
  final List<OskStudentInternalExamHistoryItem> examHistory;

  const OskStudentDetailRemoteData({
    this.completedSlideIds = const <String>{},
    this.completedModuleIds = const <int>{},
    this.moduleQuizBestScores = const <int, int>{},
    this.activeStudySecondsPerModule = const <int, int>{},
    this.examHistory = const <OskStudentInternalExamHistoryItem>[],
  });

  factory OskStudentDetailRemoteData.fromFirestore({
    Map<String, dynamic>? snapshotData,
    List<Map<String, dynamic>> protocolDocs = const <Map<String, dynamic>>[],
  }) {
    final Set<String> slides = <String>{};
    final Set<int> completedModules = <int>{};
    final Map<int, int> quizScores = <int, int>{};
    final Map<int, int> studySeconds = <int, int>{};
    final List<OskStudentInternalExamHistoryItem> snapshotExams =
        <OskStudentInternalExamHistoryItem>[];

    if (snapshotData != null) {
      final Object? rawSlides = snapshotData['completedSlideIds'];
      if (rawSlides is List) {
        for (final Object? item in rawSlides) {
          final String id = item?.toString().trim() ?? '';
          if (id.isNotEmpty) {
            slides.add(id);
          }
        }
      }

      final Object? rawCompletedMods = snapshotData['completedModuleIds'];
      if (rawCompletedMods is List) {
        for (final Object? item in rawCompletedMods) {
          final int? modNum =
              item is num ? item.toInt() : int.tryParse(item?.toString() ?? '');
          if (modNum != null && modNum >= 1 && modNum <= 22) {
            completedModules.add(modNum);
          }
        }
      }

      _parseQuizScoresMap(snapshotData['moduleQuizBestScores'], quizScores);
      _parseQuizScoresMap(snapshotData['moduleQuizScores'], quizScores);

      _parseIntMap(
        snapshotData['activeStudySecondsPerModule'],
        studySeconds,
      );
      _parseIntMap(snapshotData['studySecondsByModule'], studySeconds);

      final Object? rawAttempts = snapshotData['internalExamAttempts'];
      if (rawAttempts is List) {
        for (int i = 0; i < rawAttempts.length; i++) {
          final Object? raw = rawAttempts[i];
          if (raw is! Map) continue;
          final Map<String, dynamic> map = Map<String, dynamic>.from(
            raw.map((Object? k, Object? v) => MapEntry(k.toString(), v)),
          );
          final int score = (map['score'] as num?)?.toInt() ?? 0;
          final int maxScore = (map['maxScore'] as num?)?.toInt() ?? 74;
          final int durationSec =
              (map['durationSeconds'] as num?)?.toInt() ?? 0;
          final DateTime? attemptedAt = _parseDateTime(map['attemptedAt']);
          if (attemptedAt == null) continue;
          snapshotExams.add(
            OskStudentInternalExamHistoryItem(
              attemptNumber: i + 1,
              completedAt: attemptedAt,
              durationSeconds: durationSec,
              score: score.clamp(0, maxScore),
              maxScore: maxScore,
              passed: score >= 68,
              protocolId: map['attemptId'] as String?,
            ),
          );
        }
      }
    }

    final List<Map<String, dynamic>> sortedProtocols =
        List<Map<String, dynamic>>.from(protocolDocs);
    sortedProtocols.sort((Map<String, dynamic> a, Map<String, dynamic> b) {
      final DateTime dtA =
          _parseDateTime(a['createdAt']) ?? DateTime.fromMillisecondsSinceEpoch(0);
      final DateTime dtB =
          _parseDateTime(b['createdAt']) ?? DateTime.fromMillisecondsSinceEpoch(0);
      return dtA.compareTo(dtB);
    });

    final List<OskStudentInternalExamHistoryItem> protocolItems =
        <OskStudentInternalExamHistoryItem>[];
    for (int i = 0; i < sortedProtocols.length; i++) {
      final Map<String, dynamic> proto = sortedProtocols[i];
      final int score = ((proto['score'] as num?)?.toInt() ?? 0).clamp(0, 74);
      final bool passed = (proto['passed'] as bool?) ?? (score >= 68);
      final DateTime completedAt =
          _parseDateTime(proto['createdAt']) ?? DateTime.now();
      final int durationSec = (proto['durationSeconds'] as num?)?.toInt() ?? 0;
      protocolItems.add(
        OskStudentInternalExamHistoryItem(
          attemptNumber: i + 1,
          completedAt: completedAt,
          durationSeconds: durationSec,
          score: score,
          passed: passed,
          protocolId: proto['protocolId'] as String?,
          sha256: proto['sha256'] as String?,
        ),
      );
    }

    final List<OskStudentInternalExamHistoryItem> finalExams =
        (protocolItems.isNotEmpty ? protocolItems : snapshotExams)
            .reversed
            .toList(growable: false);

    return OskStudentDetailRemoteData(
      completedSlideIds: Set<String>.unmodifiable(slides),
      completedModuleIds: Set<int>.unmodifiable(completedModules),
      moduleQuizBestScores: Map<int, int>.unmodifiable(quizScores),
      activeStudySecondsPerModule: Map<int, int>.unmodifiable(studySeconds),
      examHistory: List<OskStudentInternalExamHistoryItem>.unmodifiable(
        finalExams,
      ),
    );
  }

  static void _parseQuizScoresMap(Object? raw, Map<int, int> target) {
    if (raw is! Map) return;
    raw.forEach((Object? key, Object? value) {
      final int? modId = int.tryParse(key?.toString() ?? '');
      if (modId == null) return;
      if (value is num) {
        final int pct = value.round().clamp(0, 100);
        final int prev = target[modId] ?? -1;
        if (pct > prev) {
          target[modId] = pct;
        }
      } else if (value is Map) {
        final Object? scoreObj = value['scorePercent'];
        if (scoreObj is num) {
          final int pct = scoreObj.round().clamp(0, 100);
          final int prev = target[modId] ?? -1;
          if (pct > prev) {
            target[modId] = pct;
          }
        }
      }
    });
  }

  static void _parseIntMap(Object? raw, Map<int, int> target) {
    if (raw is! Map) return;
    raw.forEach((Object? key, Object? value) {
      final int? modId = int.tryParse(key?.toString() ?? '');
      if (modId == null || value is! num) return;
      final int val = value.round().clamp(0, 1000000);
      final int prev = target[modId] ?? 0;
      if (val > prev) {
        target[modId] = val;
      }
    });
  }

  static DateTime? _parseDateTime(Object? raw) {
    if (raw is Timestamp) {
      return raw.toDate();
    }
    if (raw is DateTime) {
      return raw;
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return DateTime.tryParse(raw.trim());
    }
    if (raw is int && raw > 0) {
      return DateTime.fromMillisecondsSinceEpoch(raw);
    }
    return null;
  }
}

/// Zdalny odczyt szczegółowych postępów kursanta (`progress/snapshot` + `protocols`).
abstract interface class OskStudentDetailRemoteGateway {
  Future<OskStudentDetailRemoteData> fetchStudentDetail({
    required String schoolId,
    required String studentId,
  });
}

/// Produkcyjna implementacja [OskStudentDetailRemoteGateway] czytająca Firestore.
class FirestoreOskStudentDetailRemoteGateway
    implements OskStudentDetailRemoteGateway {
  final FirebaseFirestore? _injectedFirestore;
  final Duration requestTimeout;

  FirestoreOskStudentDetailRemoteGateway({
    FirebaseFirestore? firestore,
    this.requestTimeout = const Duration(seconds: 12),
  }) : _injectedFirestore = firestore;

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

  static String _normalizeSegment(String value) =>
      value.trim().replaceAll('/', '_');

  @override
  Future<OskStudentDetailRemoteData> fetchStudentDetail({
    required String schoolId,
    required String studentId,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = _normalizeSegment(schoolId);
    final String cleanStudentId = _normalizeSegment(studentId);
    if (firestore == null || cleanSchoolId.isEmpty || cleanStudentId.isEmpty) {
      return const OskStudentDetailRemoteData();
    }

    Map<String, dynamic>? snapshotData;
    List<Map<String, dynamic>> protocolDocs = const <Map<String, dynamic>>[];

    try {
      final DocumentSnapshot<Map<String, dynamic>> snap = await firestore
          .collection('schools')
          .doc(cleanSchoolId)
          .collection('students')
          .doc(cleanStudentId)
          .collection('progress')
          .doc('snapshot')
          .get()
          .timeout(requestTimeout);
      if (snap.exists) {
        snapshotData = snap.data();
      }
    } on FirebaseException catch (error) {
      AppLogger.instance.info(
        'OskStudentDetail',
        'Błąd odczytu progress/snapshot (${error.code}): ${error.message}',
      );
    } on TimeoutException {
      // Zachowujemy pusty snapshot przy przekroczeniu czasu.
    } catch (error) {
      if (!PlatformEnv.isSocketException(error)) {
        AppLogger.instance.info(
          'OskStudentDetail',
          'Błąd pobierania snapshotu kursanta: $error',
        );
      }
    }

    try {
      final QuerySnapshot<Map<String, dynamic>> protocolsSnap = await firestore
          .collection('schools')
          .doc(cleanSchoolId)
          .collection('protocols')
          .where('studentId', isEqualTo: cleanStudentId)
          .get()
          .timeout(requestTimeout);
      protocolDocs = protocolsSnap.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> d) => <String, dynamic>{
              ...d.data(),
              'protocolId': d.id,
            },
          )
          .toList(growable: false);
    } on FirebaseException catch (error) {
      AppLogger.instance.info(
        'OskStudentDetail',
        'Błąd odczytu protocols (${error.code}): ${error.message}',
      );
    } on TimeoutException {
      // Zachowujemy pustą historię protokołów przy timeout.
    } catch (error) {
      if (!PlatformEnv.isSocketException(error)) {
        AppLogger.instance.info(
          'OskStudentDetail',
          'Błąd pobierania protokołów kursanta: $error',
        );
      }
    }

    return OskStudentDetailRemoteData.fromFirestore(
      snapshotData: snapshotData,
      protocolDocs: protocolDocs,
    );
  }
}

/// Pojedynczy rekord słabego działu wyliczony w Raporcie AI przed jazdą w mieście.
@immutable
class OskStudentUrbanRiskArea {
  final String topicTitle;
  final int accuracyPercent;
  final String riskNote;

  const OskStudentUrbanRiskArea({
    required this.topicTitle,
    required this.accuracyPercent,
    required this.riskNote,
  });
}

/// Raport AI dla instruktora jazdy praktycznej przed pierwszą jazdą w mieście.
@immutable
class OskStudentAiUrbanReport {
  final List<OskStudentUrbanRiskArea> weakAreas;
  final String recommendationForFirstHours;

  const OskStudentAiUrbanReport({
    required this.weakAreas,
    required this.recommendationForFirstHours,
  });
}

/// Dane pojedynczego modułu e-wykładów dla kursanta w Panelu Instruktora.
@immutable
class OskStudentModuleProgressItem {
  final int moduleNumber;
  final String title;
  final int spentMinutes;
  final int requiredMinutes;
  final int? quizScorePercent;
  final bool isCompleted;
  final bool isInProgress;

  const OskStudentModuleProgressItem({
    required this.moduleNumber,
    required this.title,
    required this.spentMinutes,
    required this.requiredMinutes,
    required this.quizScorePercent,
    required this.isCompleted,
    required this.isInProgress,
  });
}

/// Dane pojedynczego podejścia do egzaminu wewnętrznego OSK.
@immutable
class OskStudentInternalExamHistoryItem {
  final int attemptNumber;
  final DateTime completedAt;
  final int durationSeconds;
  final int score;
  final int maxScore;
  final bool passed;
  final String? protocolId;
  final String? sha256;

  const OskStudentInternalExamHistoryItem({
    required this.attemptNumber,
    required this.completedAt,
    required this.durationSeconds,
    required this.score,
    this.maxScore = 74,
    required this.passed,
    this.protocolId,
    this.sha256,
  });

  String get formattedDuration {
    final int minutes = durationSeconds ~/ 60;
    final int seconds = durationSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')} min '
        '${seconds.toString().padLeft(2, '0')} s';
  }
}

/// Otwiera boczny panel „Rentgen Wiedzy Kursanta dla Instruktora”.
Future<void> showOskAdminStudentDetailDrawer({
  required BuildContext context,
  required OskAdminStudentRecord student,
  required OskAdminSchoolProfile school,
  String? schoolId,
  String? instructorUid,
  OskStudentDetailRemoteGateway? remoteGateway,
  OskPracticalLessonsChecklistService? checklistService,
  void Function(OskAdminStudentRecord student, String mode)?
      onUnlockInternalExam,
  void Function(OskAdminStudentRecord student)? onApproveForPracticalDrives,
  void Function(OskAdminStudentRecord student, String taskDescription)?
      onAssignHomework,
  void Function(
    OskAdminStudentRecord student,
    OskStudentInternalExamHistoryItem? attempt,
  )? onOpenProtocolA4,
  void Function(OskAdminStudentRecord student)? onOpenTrainingCardA4,
}) {
  final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
  final Duration duration =
      reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Zamknij panel kursanta',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: duration,
    pageBuilder: (
      BuildContext dialogContext,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
    ) {
      return Align(
        alignment: Alignment.centerRight,
        child: Material(
          color: Colors.transparent,
          child: OskAdminStudentDetailDrawer(
            student: student,
            school: school,
            schoolId: schoolId,
            instructorUid: instructorUid,
            remoteGateway: remoteGateway,
            checklistService: checklistService,
            onClose: () => Navigator.of(dialogContext).pop(),
            onUnlockInternalExam: onUnlockInternalExam,
            onApproveForPracticalDrives: onApproveForPracticalDrives,
            onAssignHomework: onAssignHomework,
            onOpenProtocolA4: onOpenProtocolA4,
            onOpenTrainingCardA4: onOpenTrainingCardA4,
          ),
        ),
      );
    },
    transitionBuilder: (
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
      Widget child,
    ) {
      if (reduceMotion) {
        return child;
      }
      final Animation<Offset> offsetAnimation = Tween<Offset>(
        begin: const Offset(1.0, 0.0),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
      );
      return SlideTransition(position: offsetAnimation, child: child);
    },
  );
}

/// Szczegółowy panel diagnostyczny kursanta („Rentgen Wiedzy Kursanta dla Instruktora”).
class OskAdminStudentDetailDrawer extends StatefulWidget {
  final OskAdminStudentRecord student;
  final OskAdminSchoolProfile school;
  final String? schoolId;
  final String? instructorUid;
  final OskStudentDetailRemoteGateway? remoteGateway;
  final OskPracticalLessonsChecklistService? checklistService;
  final VoidCallback? onClose;
  final void Function(OskAdminStudentRecord student, String mode)?
      onUnlockInternalExam;
  final void Function(OskAdminStudentRecord student)?
      onApproveForPracticalDrives;
  final void Function(OskAdminStudentRecord student, String taskDescription)?
      onAssignHomework;
  final void Function(
    OskAdminStudentRecord student,
    OskStudentInternalExamHistoryItem? attempt,
  )? onOpenProtocolA4;
  final void Function(OskAdminStudentRecord student)? onOpenTrainingCardA4;

  const OskAdminStudentDetailDrawer({
    super.key,
    required this.student,
    required this.school,
    this.schoolId,
    this.instructorUid,
    this.remoteGateway,
    this.checklistService,
    this.onClose,
    this.onUnlockInternalExam,
    this.onApproveForPracticalDrives,
    this.onAssignHomework,
    this.onOpenProtocolA4,
    this.onOpenTrainingCardA4,
  });

  /// Buduje deterministyczny Raport AI dla instruktora przed jazdą w mieście.
  static OskStudentAiUrbanReport buildAiUrbanReport(
    OskAdminStudentRecord student,
  ) {
    final int baseScore = student.internalExamScore != null
        ? ((student.internalExamScore! / 74) * 100).round()
        : (55 + (student.completedModules * 2)).clamp(48, 88);

    final String primaryWeak = student.weakestTopic.trim().isEmpty
        ? 'Pierwszeństwo na skrzyżowaniach'
        : student.weakestTopic.trim();

    final bool hasMinimalGaps =
        primaryWeak.toLowerCase().contains('brak krytycznych');

    final List<OskStudentUrbanRiskArea> areas = <OskStudentUrbanRiskArea>[
      OskStudentUrbanRiskArea(
        topicTitle: hasMinimalGaps
            ? 'Pierwszeństwo na skrzyżowaniach'
            : primaryWeak,
        accuracyPercent: (baseScore - 18).clamp(38, 86),
        riskNote:
            'Zwróć uwagę na ocenę odległości pojazdów nadjeżdżających z prawej strony i stosowanie zasady ograniczonego zaufania.',
      ),
      OskStudentUrbanRiskArea(
        topicTitle: 'Sygnalizacja świetlna S-2 (warunkowy skręt w prawo)',
        accuracyPercent: (baseScore - 12).clamp(44, 89),
        riskNote:
            'Przypomnij o bezwzględnym zatrzymaniu przed sygnalizatorem i ustąpieniu pieszym oraz rowerzystom przed wjazdem na skrzyżowanie.',
      ),
      OskStudentUrbanRiskArea(
        topicTitle: 'Przejazdy kolejowe i tramwajowe (A-9 / A-10 / A-21)',
        accuracyPercent: (baseScore - 9).clamp(48, 91),
        riskNote:
            'Sprawdź nawyk obserwacji torowiska w obu kierunkach oraz upewnij się, że kursant nie wjeżdża na przejazd bez miejsca do zjazdu.',
      ),
    ];

    final String recommendation = student.isTheoryPassed
        ? 'Kursant ma zaliczoną teorię (${student.internalExamScore ?? 68}/74 pkt). '
            'Na pierwszych 2 godzinach w mieście zacznij od strefy spokojnego ruchu, '
            'a następnie zaplanuj 3 skrzyżowania z sygnalizacją S-2 i jeden przejazd z torowiskiem, '
            'aby utrwalić obserwację lusterek i martwego pola.'
        : 'Kursant jest w trakcie teorii (${student.completedModules}/${student.totalModules} modułów). '
            'Przed wyjazdem w gęsty ruch miejski przećwicz na placu ruszanie, obserwację znaków pionowych '
            'oraz bezpieczne zatrzymanie przed przejściem dla pieszych i sygnalizatorem S-2.';

    return OskStudentAiUrbanReport(
      weakAreas: areas,
      recommendationForFirstHours: recommendation,
    );
  }

  /// Buduje szczegółowy wykaz wszystkich 22 modułów e-wykładów kursanta
  /// wyłącznie na podstawie realnego snapshotu z Firestore (`progress/snapshot`)
  /// oraz zapisanego licznika ukończonych modułów kursanta.
  static List<OskStudentModuleProgressItem> buildModuleBreakdown(
    OskAdminStudentRecord student, {
    OskStudentDetailRemoteData? remoteData,
  }) {
    const List<OskModule> catalog = OskCourseCurriculumCatalog.allModules;
    final int completedCount =
        student.completedModules.clamp(0, catalog.length);
    final bool hasSnapshotModuleData = remoteData != null &&
        (remoteData.completedModuleIds.isNotEmpty ||
            remoteData.completedSlideIds.isNotEmpty ||
            remoteData.moduleQuizBestScores.isNotEmpty ||
            remoteData.activeStudySecondsPerModule.isNotEmpty);

    final List<OskStudentModuleProgressItem> items =
        <OskStudentModuleProgressItem>[];

    for (int i = 0; i < catalog.length; i++) {
      final OskModule module = catalog[i];
      final int requiredMinutes =
          module.legalHoursCount * OskCourseCurriculumModel.lessonHourMinutes;

      final int spentSeconds =
          remoteData?.activeStudySecondsPerModule[module.moduleNumber] ?? 0;
      final int spentMinutes = (spentSeconds / 60).round();
      final int? quizScore =
          remoteData?.moduleQuizBestScores[module.moduleNumber];

      final bool completedBySlides = remoteData != null &&
          module.slides.isNotEmpty &&
          module.slides.every(
            (OskLessonSlide s) => remoteData.completedSlideIds.contains(s.id),
          );
      final bool completedBySnapshot = remoteData != null &&
          (remoteData.completedModuleIds.contains(module.moduleNumber) ||
              completedBySlides);

      final bool isDone = hasSnapshotModuleData
          ? (completedBySnapshot || i < completedCount)
          : i < completedCount;

      final bool hasAnyProgressInSnapshot = remoteData != null &&
          (spentSeconds > 0 ||
              quizScore != null ||
              module.slides.any(
                (OskLessonSlide s) =>
                    remoteData.completedSlideIds.contains(s.id),
              ));

      final bool isCurrent = !isDone &&
          (hasAnyProgressInSnapshot ||
              (i == completedCount && student.studyHoursCompleted > 0));

      items.add(
        OskStudentModuleProgressItem(
          moduleNumber: module.moduleNumber,
          title: module.titlePl,
          spentMinutes: spentMinutes,
          requiredMinutes: requiredMinutes,
          quizScorePercent: quizScore,
          isCompleted: isDone,
          isInProgress: isCurrent,
        ),
      );
    }

    return items;
  }

  /// Zwraca realną listę podejść do egzaminu wewnętrznego OSK z kolekcji
  /// `protocols` oraz `progress/snapshot`.
  static List<OskStudentInternalExamHistoryItem> buildExamHistory(
    OskAdminStudentRecord student, {
    OskStudentDetailRemoteData? remoteData,
  }) {
    if (remoteData == null || remoteData.examHistory.isEmpty) {
      return const <OskStudentInternalExamHistoryItem>[];
    }
    return remoteData.examHistory;
  }

  @override
  State<OskAdminStudentDetailDrawer> createState() =>
      _OskAdminStudentDetailDrawerState();
}

class _OskAdminStudentDetailDrawerState
    extends State<OskAdminStudentDetailDrawer> {
  late OskAdminStudentRecord _student;
  OskStudentDetailRemoteData? _remoteData;
  bool _isLoadingRemote = false;
  String? _localFeedback;

  String get _resolvedSchoolId {
    final String? explicit = widget.schoolId?.trim();
    if (explicit != null && explicit.isNotEmpty) {
      return explicit;
    }
    return widget.school.schoolCode.trim();
  }

  OskStudentDetailRemoteGateway? _resolveRemoteGateway() {
    if (widget.remoteGateway != null) {
      return widget.remoteGateway;
    }
    if (!FirebaseBootstrap.isAvailable) {
      return null;
    }
    return FirestoreOskStudentDetailRemoteGateway();
  }

  @override
  void initState() {
    super.initState();
    _student = widget.student;
    unawaited(_loadRemoteData());
  }

  @override
  void didUpdateWidget(covariant OskAdminStudentDetailDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool studentChanged = oldWidget.student.id != widget.student.id;
    final bool schoolChanged = oldWidget.schoolId != widget.schoolId ||
        oldWidget.school.schoolCode != widget.school.schoolCode;
    final bool gatewayChanged = oldWidget.remoteGateway != widget.remoteGateway;
    if (oldWidget.student != widget.student) {
      _student = widget.student;
    }
    if (studentChanged || schoolChanged || gatewayChanged) {
      unawaited(_loadRemoteData());
    }
  }

  Future<void> _loadRemoteData() async {
    final OskStudentDetailRemoteGateway? gateway = _resolveRemoteGateway();
    final String schoolId = _resolvedSchoolId;
    final String studentId = _student.id.trim();
    if (gateway == null || schoolId.isEmpty || studentId.isEmpty) {
      return;
    }
    if (mounted) {
      setState(() => _isLoadingRemote = true);
    }
    final OskStudentDetailRemoteData data = await gateway.fetchStudentDetail(
      schoolId: schoolId,
      studentId: studentId,
    );
    if (!mounted) return;
    setState(() {
      _remoteData = data;
      _isLoadingRemote = false;
    });
  }

  String _formatDate(DateTime dt) {
    final String day = dt.day.toString().padLeft(2, '0');
    final String month = dt.month.toString().padLeft(2, '0');
    return '$day.$month.${dt.year}';
  }

  String _formatDateTime(DateTime dt) {
    final String hh = dt.hour.toString().padLeft(2, '0');
    final String mm = dt.minute.toString().padLeft(2, '0');
    return '${_formatDate(dt)} $hh:$mm';
  }

  Future<void> _copyAccessCode() async {
    await Clipboard.setData(ClipboardData(text: _student.effectiveAccessCode));
    if (!mounted) return;
    setState(() {
      _localFeedback =
          'Skopiowano kod aktywacyjny ${_student.effectiveAccessCode} do schowka.';
    });
  }

  Future<void> _handleUnlockInternalExam() async {
    final String? chosenMode = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        final AppColorExtension colors = dialogContext.appColors;
        return AlertDialog(
          backgroundColor: colors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: colors.border),
          ),
          title: Text(
            'Odblokuj Egzamin Wewnętrzny',
            style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
          ),
          content: Text(
            'Wybierz tryb odblokowania egzaminu wewnętrznego dla ${_student.fullName}:',
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Anuluj'),
            ),
            OutlinedButton(
              key: const Key('osk_unlock_mode_ext_button'),
              onPressed: () =>
                  Navigator.of(dialogContext).pop('eksternistyczny'),
              child: const Text('Eksternistyczny'),
            ),
            FilledButton(
              key: const Key('osk_unlock_mode_stationary_button'),
              onPressed: () => Navigator.of(dialogContext).pop('stacjonarny'),
              child: const Text('Stacjonarny (OSK)'),
            ),
          ],
        );
      },
    );

    if (chosenMode == null || !mounted) return;

    setState(() {
      _student = _student.copyWith(
        internalExamUnlocked: true,
        internalExamMode: chosenMode,
      );
      _localFeedback =
          'Odblokowano Egzamin Wewnętrzny (tryb $chosenMode) dla ${_student.fullName}.';
    });
    widget.onUnlockInternalExam?.call(_student, chosenMode);
  }

  void _handleApprovePracticalDrives() {
    setState(() {
      _student = _student.copyWith(
        practicalDrivesApproved: true,
        firstDriveTomorrow: true,
      );
      _localFeedback =
          'Zatwierdzono dopuszczenie do jazd praktycznych dla ${_student.fullName}.';
    });
    widget.onApproveForPracticalDrives?.call(_student);
  }

  Future<void> _handleAssignHomework() async {
    final OskStudentAiUrbanReport report =
        OskAdminStudentDetailDrawer.buildAiUrbanReport(_student);
    final String defaultNote =
        'Powtórka celowana: ${report.weakAreas.first.topicTitle} oraz '
        '${report.weakAreas[1].topicTitle} (min. 20 pytań + symulacja).';

    final OskInstructorAssignment? created = await showOskAssignHomeworkDialog(
      context: context,
      studentId: _student.id,
      studentName: _student.fullName,
      instructorName: _student.assignedInstructor,
      initialNote: defaultNote,
      confirmButtonKey: const Key('osk_student_homework_submit'),
    );

    if (created == null || !mounted) return;

    final String summary = '${created.title} — ${created.instructorNote}';
    setState(() {
      _localFeedback =
          'Zlecono zadanie dla ${_student.fullName}: ${created.title}';
    });
    widget.onAssignHomework?.call(_student, summary);
  }

  void _openExamProtocolScreen([OskStudentInternalExamHistoryItem? attempt]) {
    if (widget.onOpenProtocolA4 != null) {
      widget.onOpenProtocolA4!(_student, attempt);
      return;
    }

    final int score = attempt?.score ?? _student.internalExamScore ?? 0;
    final DateTime completedAt = attempt?.completedAt ?? DateTime.now();
    final int durationSec = attempt?.durationSeconds ?? 0;

    final OskInternalExamAttemptRecord attemptRecord =
        OskInternalExamAttemptRecord(
      attemptId: attempt?.protocolId ??
          'PROTO-${_student.id}-${attempt?.attemptNumber ?? 1}',
      attemptedAt: completedAt,
      score: score,
      maxScore: 74,
      durationSeconds: durationSec,
      questions: const <OskInternalExamQuestionRecord>[],
    );

    final Set<String> completedSlides = _remoteData?.completedSlideIds ??
        <String>{
          for (final OskModule module
              in OskCourseCurriculumCatalog.allModules.take(
            _student.completedModules
                .clamp(0, OskCourseCurriculumCatalog.allModules.length),
          ))
            for (final OskLessonSlide slide in module.slides) slide.id,
        };

    final OskStudentCourseProgress studentProgress = OskStudentCourseProgress(
      studentFullName: _student.fullName,
      pkkNumber: _student.pkkNumber,
      oskSchoolName: widget.school.schoolName,
      oskAccessCode: _student.effectiveAccessCode,
      completedSlideIds: completedSlides,
      moduleQuizBestScores:
          _remoteData?.moduleQuizBestScores ?? const <int, int>{},
      activeStudySecondsPerModule:
          _remoteData?.activeStudySecondsPerModule ?? const <int, int>{},
      internalExamAttempts: <OskInternalExamAttemptRecord>[attemptRecord],
      curriculum: OskCourseCurriculumCatalog.fullCategoryBCurriculum,
    );

    final LicenseCategory category = LicenseCategory.values.firstWhere(
      (LicenseCategory c) =>
          c.code.toUpperCase() == _student.category.toUpperCase(),
      orElse: () => LicenseCategory.b,
    );

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OskExamProtocolScreen(
          progress: studentProgress,
          attempt: attemptRecord,
          category: category,
        ),
      ),
    );
  }

  Future<void> _handleOpenProtocolAndCardA4() async {
    final List<OskStudentInternalExamHistoryItem> history =
        OskAdminStudentDetailDrawer.buildExamHistory(
      _student,
      remoteData: _remoteData,
    );
    final String? selection = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        final AppColorExtension colors = dialogContext.appColors;
        return AlertDialog(
          backgroundColor: colors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: colors.border),
          ),
          title: Text(
            'Dokumentacja A4 kursanta',
            style: AppTypography.titleLarge.copyWith(color: colors.textPrimary),
          ),
          content: Text(
            'Wybierz dokument urzędowy do otwarcia lub eksportu A4 dla ${_student.fullName}:',
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Zamknij'),
            ),
            OutlinedButton(
              key: const Key('osk_doc_choice_training_card'),
              onPressed: () => Navigator.of(dialogContext).pop('card'),
              child: const Text('Karta Zajęć (A4)'),
            ),
            FilledButton(
              key: const Key('osk_doc_choice_protocol'),
              onPressed: () => Navigator.of(dialogContext).pop('protocol'),
              child: const Text('Protokół Egzaminu (A4)'),
            ),
          ],
        );
      },
    );

    if (selection == null || !mounted) return;
    if (selection == 'protocol') {
      _openExamProtocolScreen(history.isNotEmpty ? history.first : null);
    } else {
      if (widget.onOpenTrainingCardA4 != null) {
        widget.onOpenTrainingCardA4!(_student);
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const OskStudentTrainingCardScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double drawerWidth =
        screenWidth >= 760 ? 680.0 : (screenWidth * 0.96).clamp(320.0, 680.0);

    final OskStudentAiUrbanReport aiReport =
        OskAdminStudentDetailDrawer.buildAiUrbanReport(_student);
    final List<OskStudentModuleProgressItem> modules =
        OskAdminStudentDetailDrawer.buildModuleBreakdown(
      _student,
      remoteData: _remoteData,
    );
    final List<OskStudentInternalExamHistoryItem> examHistory =
        OskAdminStudentDetailDrawer.buildExamHistory(
      _student,
      remoteData: _remoteData,
    );

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () {
          widget.onClose?.call();
        },
      },
      child: Focus(
        autofocus: true,
        child: Container(
          key: const Key('osk_student_detail_drawer'),
          width: drawerWidth,
          height: double.infinity,
          decoration: BoxDecoration(
            color: colors.background,
            border: Border(left: BorderSide(color: colors.border, width: 1)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 28,
                offset: const Offset(-6, 0),
              ),
            ],
          ),
          child: SafeArea(
            child: Column(
              children: <Widget>[
                _buildHeader(colors),
                if (_localFeedback != null) _buildFeedbackBanner(colors),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _buildPkkSummaryCard(colors),
                        const SizedBox(height: 16),
                        WordPassProbabilityGaugeCard(
                          report: const WordPassProbabilityCalculator()
                              .calculateForOskStudent(_student),
                          isInstructorView: true,
                        ),
                        const SizedBox(height: 16),
                        _buildAiUrbanReportCard(colors, aiReport),
                        const SizedBox(height: 16),
                        _buildInstructorActionsCard(colors),
                        const SizedBox(height: 16),
                        OskPracticalSkillsChecklistCard(
                          studentId: _student.id,
                          schoolId: _resolvedSchoolId,
                          totalHoursCompleted: _student.practicalHoursCompleted,
                          instructorUid: widget.instructorUid,
                          service: widget.checklistService,
                          isInstructorMode: true,
                          initiallyExpanded: false,
                        ),
                        const SizedBox(height: 16),
                        _buildExamHistoryCard(colors, examHistory),
                        const SizedBox(height: 16),
                        _buildModulesCard(colors, modules),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppColorExtension colors) {
    final (Color badgeColor, Color badgeSurface) = switch (_student.status) {
      OskStudentStatus.readyForCar => (
        colors.success,
        colors.successSurface,
      ),
      OskStudentStatus.needsIntervention => (
        colors.error,
        colors.errorSurface,
      ),
      OskStudentStatus.inProgress => (
        colors.primary,
        colors.primary.withValues(alpha: 0.12),
      ),
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.biotech_rounded,
              color: colors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Rentgen Wiedzy Kursanta dla Instruktora',
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        _student.fullName,
                        style: AppTypography.headlineSmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: badgeSurface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: badgeColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        _student.status.label,
                        style: AppTypography.labelSmall.copyWith(
                          color: badgeColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Kat. ${_student.category} • ${_student.languageFlagLabel} • ${_student.groupName}',
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('osk_student_detail_close_button'),
            tooltip: 'Zamknij panel (Esc)',
            onPressed: widget.onClose ?? () => Navigator.of(context).maybePop(),
            icon: Icon(Icons.close_rounded, color: colors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackBanner(AppColorExtension colors) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: colors.successSurface,
        border: Border(bottom: BorderSide(color: colors.success)),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.check_circle_rounded, size: 18, color: colors.success),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _localFeedback!,
              style: AppTypography.bodySmall.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPkkSummaryCard(AppColorExtension colors) {
    return Container(
      key: const Key('osk_student_detail_pkk_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.badge_outlined, size: 20, color: colors.primary),
              const SizedBox(width: 8),
              Text(
                'Podsumowanie Statusu i Danych PKK',
                style: AppTypography.titleMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: <Widget>[
              _InfoTile(
                label: 'Imię i nazwisko',
                value: _student.fullName,
                colors: colors,
              ),
              _InfoTile(
                label: 'Telefon',
                value: _student.phone,
                colors: colors,
              ),
              _InfoTile(
                label: 'Numer PKK',
                value: _student.pkkNumber,
                colors: colors,
                monospace: true,
              ),
              _InfoTile(
                label: 'Instruktor prowadzący',
                value: _student.assignedInstructor,
                colors: colors,
              ),
              _InfoTile(
                label: 'Kod aktywacyjny',
                value: _student.effectiveAccessCode,
                colors: colors,
                monospace: true,
                trailing: InkWell(
                  onTap: _copyAccessCode,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.copy_rounded,
                      size: 14,
                      color: colors.primary,
                    ),
                  ),
                ),
              ),
              _InfoTile(
                label: 'Ważność pakietu',
                value: _formatDate(_student.packageExpiresAt),
                colors: colors,
              ),
              _InfoTile(
                label: 'Czas nauki / Moduły',
                value:
                    '${_student.formattedStudyDuration} • ${_student.completedModules}/${_student.totalModules}',
                colors: colors,
              ),
              _InfoTile(
                label: 'Dopuszczenie do jazd',
                value: _student.effectivePracticalApproved
                    ? 'Zatwierdzone'
                    : (_student.internalExamUnlocked
                        ? 'Egzamin odblokowany (${_student.internalExamMode ?? 'stacjonarny'})'
                        : 'Oczekuje na teorię'),
                colors: colors,
              ),
            ],
          ),
          if (_student.wordStressResistantBadge ||
              GamificationService.instance.isWordStressResistantUnlocked) ...[
            const SizedBox(height: 14),
            Container(
              key: const Key('osk_student_word_stress_badge'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.shield_rounded,
                    size: 20,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '🛡️ Odporny na Stres WORD (Zdany Najtrudniejszy Zestaw)',
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAiUrbanReportCard(
    AppColorExtension colors,
    OskStudentAiUrbanReport report,
  ) {
    return Container(
      key: const Key('osk_student_detail_ai_report_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.warningSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.warning.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.auto_awesome_rounded, size: 20, color: colors.warning),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Raport AI: Na co uważać z tym kursantem w ruchu miejskim',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...report.weakAreas.map(
            (OskStudentUrbanRiskArea area) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          area.topicTitle,
                          style: AppTypography.titleSmall.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.errorSurface,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${area.accuracyPercent}% trafności',
                          style: AppTypography.labelSmall.copyWith(
                            color: colors.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    area.riskNote,
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.primary.withValues(alpha: 0.3)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.directions_car_filled_rounded,
                  size: 18,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Rekomendacja na pierwsze godziny: ${report.recommendationForFirstHours}',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructorActionsCard(AppColorExtension colors) {
    return Container(
      key: const Key('osk_student_detail_actions_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Akcje Instruktora OSK',
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('osk_student_action_unlock_exam'),
              onPressed: _handleUnlockInternalExam,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                alignment: Alignment.centerLeft,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.lock_open_rounded, size: 18),
              label: Text(
                _student.internalExamUnlocked
                    ? '🔓 Egzamin Wewnętrzny odblokowany (${_student.internalExamMode ?? 'stacjonarny'})'
                    : '🔓 Odblokuj Egzamin Wewnętrzny (tryb stacjonarny / eksternistyczny)',
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('osk_student_action_approve_drives'),
              onPressed: _student.effectivePracticalApproved
                  ? null
                  : _handleApprovePracticalDrives,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                alignment: Alignment.centerLeft,
                backgroundColor: colors.success,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
              label: Text(
                _student.effectivePracticalApproved
                    ? '✅ Dopuszczenie do jazd praktycznych zatwierdzone'
                    : '✅ Zatwierdź dopuszczenie do jazd praktycznych',
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('osk_student_action_assign_homework'),
              onPressed: _handleAssignHomework,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                alignment: Alignment.centerLeft,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.menu_book_rounded, size: 18),
              label: const Text(
                '📚 Zleć zadanie przed kolejną jazdą',
              ),
            ),
          ),
          ListenableBuilder(
            listenable: OskInstructorAssignmentsService.instance,
            builder: (BuildContext context, Widget? _) {
              final OskInstructorAssignment? latest =
                  OskInstructorAssignmentsService.instance
                      .getLatestAssignmentForStudent(_student.id);
              if (latest == null) return const SizedBox.shrink();
              final AppColorExtension colors = context.appColors;
              final Color statusColor =
                  latest.isCompleted ? colors.success : colors.primary;
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Container(
                  key: Key('osk_drawer_assignment_status_${_student.id}'),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    'Ostatnie zadanie: ${latest.title} — ${latest.adminStatusLabel}',
                    style: AppTypography.bodySmall.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              key: const Key('osk_student_action_open_protocol_a4'),
              onPressed: _handleOpenProtocolAndCardA4,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                alignment: Alignment.centerLeft,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.description_outlined, size: 18),
              label: const Text(
                '📄 Pobierz Protokół Egzaminu Wewnętrznego i Kartę Zajęć (A4)',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExamHistoryCard(
    AppColorExtension colors,
    List<OskStudentInternalExamHistoryItem> history,
  ) {
    return Container(
      key: const Key('osk_student_detail_exam_history'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.assignment_turned_in_outlined,
                  size: 20, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Historia Egzaminów Wewnętrznych (${history.length})',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (history.isEmpty)
            Text(
              'Kursant nie przystąpił jeszcze do Egzaminu Wewnętrznego OSK.',
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            )
          else
            ...history.map((OskStudentInternalExamHistoryItem item) {
              final Color statusColor =
                  item.passed ? colors.success : colors.error;
              final Color statusSurface =
                  item.passed ? colors.successSurface : colors.errorSurface;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Podejście #${item.attemptNumber} • ${_formatDateTime(item.completedAt)}',
                            style: AppTypography.titleSmall.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.durationSeconds > 0
                                ? 'Czas trwania: ${item.formattedDuration}'
                                : (item.sha256 != null &&
                                        item.sha256!.trim().length >= 8
                                    ? 'Protokół SHA-256: ${item.sha256!.trim().substring(0, 8)}...'
                                    : 'Protokół egzaminu wewnętrznego OSK'),
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: statusSurface,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${item.score}/${item.maxScore} pkt',
                        style: AppTypography.labelMedium.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      key: Key(
                        'osk_student_exam_protocol_btn_${item.attemptNumber}',
                      ),
                      onPressed: () => _openExamProtocolScreen(item),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                      label: const Text('Protokół A4'),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildModulesCard(
    AppColorExtension colors,
    List<OskStudentModuleProgressItem> modules,
  ) {
    return Container(
      key: const Key('osk_student_detail_modules_list'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.play_lesson_outlined, size: 20, color: colors.primary),
              const SizedBox(width: 8),
              if (_isLoadingRemote)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              Expanded(
                child: Text(
                  'Szczegółowy Wykaz ${modules.length} Modułów E-Wykładów',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...modules.map((OskStudentModuleProgressItem m) {
            final Color badgeColor = m.isCompleted
                ? colors.success
                : (m.isInProgress ? colors.warning : colors.textSecondary);
            final Color badgeSurface = m.isCompleted
                ? colors.successSurface
                : (m.isInProgress
                    ? colors.warningSurface
                    : colors.surfaceElevated);
            final String statusLabel = m.isCompleted
                ? 'ZALICZONY'
                : (m.isInProgress ? 'W TRAKCIE' : 'OCZEKUJE');

            return Container(
              key: Key('osk_student_module_row_${m.moduleNumber}'),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: badgeSurface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      m.moduleNumber.toString().padLeft(2, '0'),
                      style: AppTypography.labelMedium.copyWith(
                        color: badgeColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          m.title,
                          style: AppTypography.bodyMedium.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Czas: ${m.spentMinutes} min / ${m.requiredMinutes} min',
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        m.quizScorePercent != null
                            ? '${m.quizScorePercent}%'
                            : '—',
                        style: AppTypography.titleSmall.copyWith(
                          color: badgeColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        statusLabel,
                        style: AppTypography.labelSmall.copyWith(
                          color: badgeColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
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

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  final AppColorExtension colors;
  final bool monospace;
  final Widget? trailing;

  const _InfoTile({
    required this.label,
    required this.value,
    required this.colors,
    this.monospace = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: <Widget>[
              Flexible(
                child: Text(
                  value,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontFeatures: monospace
                        ? const <FontFeature>[FontFeature.tabularFigures()]
                        : null,
                  ),
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: 4),
                trailing!,
              ],
            ],
          ),
        ],
      ),
    );
  }
}
