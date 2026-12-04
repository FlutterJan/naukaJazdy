import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/osk/data/kiosk_exam_registry_store.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_sync_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_exam_integrity_guard_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_cloud_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';

/// Etap cyklu życia Oficjalnego Egzaminu Wewnętrznego OSK.
enum OskInternalExamPhase {
  locked,
  preExamRegistration,
  inProgress,
  finished,
}

/// Powód odblokowania dostępu do Egzaminu Wewnętrznego OSK.
enum OskInternalExamUnlockReason {
  allModulesCompleted,
  instructorPinOverride,
}

/// Podsumowanie diagnostyczne pojedynczej kategorii tematycznej dla instruktora jazdy.
@immutable
class OskDiagnosticCategorySummary {
  final String categoryName;
  final int totalQuestions;
  final int correctAnswers;
  final int lostPoints;

  const OskDiagnosticCategorySummary({
    required this.categoryName,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.lostPoints,
  });

  double get accuracyPercent =>
      totalQuestions == 0 ? 100.0 : (correctAnswers / totalQuestions) * 100.0;
}

/// Niezmienny stan sesji Oficjalnego Egzaminu Wewnętrznego Teoretycznego OSK.
@immutable
class OskInternalExamState {
  static const String passedStatusBanner =
      '🟢 EGZAMIN WEWNĘTRZNY ZALICZONY – DOPUSZCZONY DO JAZD PRAKTYCZNYCH';
  static const String failedStatusBanner =
      '🔴 EGZAMIN WEWNĘTRZNY NIEZALICZONY';

  final OskInternalExamPhase phase;
  final bool isUnlocked;
  final OskInternalExamUnlockReason? unlockReason;
  final String studentFullName;
  final String pkkNumber;
  final String oskSchoolName;
  final LicenseCategory category;
  final WordExamSheet? sheet;
  final int currentQuestionIndex;
  final List<OskInternalExamQuestionRecord> records;
  final bool isBasicReadingPhase;
  final int remainingSeconds;
  final int totalElapsedSeconds;
  final OskInternalExamAttemptRecord? completedAttempt;
  final String? errorMessage;
  final bool isSaving;
  final bool isVerifyingPin;

  const OskInternalExamState({
    required this.phase,
    required this.isUnlocked,
    this.unlockReason,
    this.studentFullName = '',
    this.pkkNumber = '',
    this.oskSchoolName = '',
    this.category = LicenseCategory.b,
    this.sheet,
    this.currentQuestionIndex = 0,
    this.records = const <OskInternalExamQuestionRecord>[],
    this.isBasicReadingPhase = false,
    this.remainingSeconds = 0,
    this.totalElapsedSeconds = 0,
    this.completedAttempt,
    this.errorMessage,
    this.isSaving = false,
    this.isVerifyingPin = false,
  });

  /// Rygor państwowy: podpowiedzi oraz AI Instruktor są zawsze wyłączone.
  bool get hintsAllowed => false;
  bool get aiInstructorAllowed => false;

  int get totalQuestions =>
      sheet?.totalQuestions ?? WordExamGenerator.totalQuestionsCount;

  QuestionModel? get currentQuestion {
    final WordExamSheet? activeSheet = sheet;
    if (activeSheet == null) return null;
    final List<QuestionModel> all = activeSheet.questions;
    if (currentQuestionIndex < 0 || currentQuestionIndex >= all.length) {
      return null;
    }
    return all[currentQuestionIndex];
  }

  int get currentScore => records.fold<int>(
        0,
        (int sum, OskInternalExamQuestionRecord record) =>
            sum + (record.isCorrect ? record.pointsValue : 0),
      );

  bool get passed =>
      completedAttempt?.passed ??
      WordExamGenerator.isPassingScore(currentScore);

  String get statusBannerText =>
      passed ? passedStatusBanner : failedStatusBanner;

  OskInternalExamState copyWith({
    OskInternalExamPhase? phase,
    bool? isUnlocked,
    OskInternalExamUnlockReason? unlockReason,
    bool clearUnlockReason = false,
    String? studentFullName,
    String? pkkNumber,
    String? oskSchoolName,
    LicenseCategory? category,
    WordExamSheet? sheet,
    bool clearSheet = false,
    int? currentQuestionIndex,
    List<OskInternalExamQuestionRecord>? records,
    bool? isBasicReadingPhase,
    int? remainingSeconds,
    int? totalElapsedSeconds,
    OskInternalExamAttemptRecord? completedAttempt,
    bool clearCompletedAttempt = false,
    String? errorMessage,
    bool clearErrorMessage = false,
    bool? isSaving,
    bool? isVerifyingPin,
  }) {
    return OskInternalExamState(
      phase: phase ?? this.phase,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockReason:
          clearUnlockReason ? null : (unlockReason ?? this.unlockReason),
      studentFullName: studentFullName ?? this.studentFullName,
      pkkNumber: pkkNumber ?? this.pkkNumber,
      oskSchoolName: oskSchoolName ?? this.oskSchoolName,
      category: category ?? this.category,
      sheet: clearSheet ? null : (sheet ?? this.sheet),
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      records: records ?? this.records,
      isBasicReadingPhase: isBasicReadingPhase ?? this.isBasicReadingPhase,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      totalElapsedSeconds: totalElapsedSeconds ?? this.totalElapsedSeconds,
      completedAttempt: clearCompletedAttempt
          ? null
          : (completedAttempt ?? this.completedAttempt),
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      isSaving: isSaving ?? this.isSaving,
      isVerifyingPin: isVerifyingPin ?? this.isVerifyingPin,
    );
  }
}

/// Silnik Oficjalnego Egzaminu Wewnętrznego Teoretycznego OSK zgodny z Ustawą
/// o kierujących pojazdami (32 pytania WORD: 20 podstawowych + 12 specjalistycznych,
/// 74 pkt, próg zaliczenia 68/74 pkt, brak podpowiedzi i AI Instruktora).
class OskInternalExamService extends ChangeNotifier {
  static const int basicAnswerSeconds = 15;
  static final RegExp pkkRegExp = RegExp(r'^\d{20}$');

  final OskCourseRepository _courseRepository;
  final WordExamGenerator _examGenerator;
  final String Function()? _instructorPinProvider;
  final String Function()? _schoolIdProvider;
  final OskSchoolPinVerifier _pinVerifier;
  final DateTime Function() _clock;
  final OskExamIntegrityGuardService _integrityGuard;
  final bool _ownsIntegrityGuard;

  late OskInternalExamState _state;
  int _currentQuestionElapsedSeconds = 0;

  OskInternalExamService({
    OskCourseRepository? courseRepository,
    WordExamGenerator? examGenerator,
    String Function()? instructorPinProvider,
    String Function()? schoolIdProvider,
    OskSchoolPinVerifier? pinVerifier,
    DateTime Function()? clock,
    OskExamIntegrityGuardService? integrityGuard,
    LicenseCategory initialCategory = LicenseCategory.b,
  })  : _courseRepository = courseRepository ?? OskCourseRepository.instance,
        _examGenerator = examGenerator ?? WordExamGenerator.instance,
        _instructorPinProvider = instructorPinProvider,
        _schoolIdProvider = schoolIdProvider,
        _pinVerifier =
            pinVerifier ?? OskSchoolCloudService.instance.verifySchoolPin,
        _clock = clock ?? DateTime.now,
        _ownsIntegrityGuard = integrityGuard == null,
        _integrityGuard =
            integrityGuard ?? OskExamIntegrityGuardService(clock: clock) {
    final OskStudentCourseProgress progress = _courseRepository.progress;
    final bool unlockedByModules = progress.areAllModulesCompleted;
    _state = OskInternalExamState(
      phase: unlockedByModules
          ? OskInternalExamPhase.preExamRegistration
          : OskInternalExamPhase.locked,
      isUnlocked: unlockedByModules,
      unlockReason: unlockedByModules
          ? OskInternalExamUnlockReason.allModulesCompleted
          : null,
      studentFullName: progress.studentFullName,
      pkkNumber: progress.pkkNumber,
      oskSchoolName: progress.oskSchoolName,
      category: initialCategory,
    );
  }

  OskInternalExamState get state => _state;
  OskExamIntegrityGuardService get integrityGuard => _integrityGuard;

  @override
  void dispose() {
    if (_ownsIntegrityGuard) {
      _integrityGuard.dispose();
    }
    super.dispose();
  }

  /// Odświeża uprawnienia kursanta na podstawie zaliczenia 15 modułów wykładowych.
  void refreshEligibility() {
    final OskStudentCourseProgress progress = _courseRepository.progress;
    final bool unlockedByModules = progress.areAllModulesCompleted;
    if (unlockedByModules && !_state.isUnlocked) {
      _state = _state.copyWith(
        phase: _state.phase == OskInternalExamPhase.locked
            ? OskInternalExamPhase.preExamRegistration
            : _state.phase,
        isUnlocked: true,
        unlockReason: OskInternalExamUnlockReason.allModulesCompleted,
        studentFullName: _state.studentFullName.isEmpty
            ? progress.studentFullName
            : _state.studentFullName,
        pkkNumber:
            _state.pkkNumber.isEmpty ? progress.pkkNumber : _state.pkkNumber,
        oskSchoolName: _state.oskSchoolName.isEmpty
            ? progress.oskSchoolName
            : _state.oskSchoolName,
        clearErrorMessage: true,
      );
      notifyListeners();
    }
  }

  /// Odblokowuje Egzamin Wewnętrzny natychmiast za pomocą Kodu / PIN-u Instruktora
  /// (weryfikowanego serwerowo przez Cloud Function `verifySchoolPin`).
  Future<bool> unlockWithInstructorPin(
    String pin, {
    String? schoolId,
  }) async {
    final String normalizedInput = pin.trim();
    if (!KioskStationConfig.isValidPin(normalizedInput)) {
      _state = _state.copyWith(
        errorMessage: 'PIN Instruktora OSK musi składać się z dokładnie 4 cyfr.',
      );
      notifyListeners();
      return false;
    }

    if (_instructorPinProvider != null) {
      final String expectedPin = _instructorPinProvider().trim();
      if (expectedPin.isEmpty) {
        _state = _state.copyWith(
          errorMessage:
              'PIN szkoły nie został jeszcze ustawiony. Właściciel OSK musi '
              'ustawić własny 4-cyfrowy PIN w kreatorze szkoły.',
        );
        notifyListeners();
        return false;
      }
      if (normalizedInput != expectedPin) {
        _state = _state.copyWith(
          errorMessage: 'Nieprawidłowy Kod / PIN Instruktora.',
        );
        notifyListeners();
        return false;
      }
      _state = _state.copyWith(
        isUnlocked: true,
        unlockReason: OskInternalExamUnlockReason.instructorPinOverride,
        phase: _state.phase == OskInternalExamPhase.locked
            ? OskInternalExamPhase.preExamRegistration
            : _state.phase,
        clearErrorMessage: true,
      );
      notifyListeners();
      return true;
    }

    final String effectiveSchoolId = (schoolId ?? '').trim().isNotEmpty
        ? schoolId!.trim()
        : (_schoolIdProvider?.call().trim().isNotEmpty == true
            ? _schoolIdProvider!().trim()
            : (OskVoucherService.instance.activeVoucher?.payload.schoolId
                        .trim()
                        .isNotEmpty ==
                    true
                ? OskVoucherService.instance.activeVoucher!.payload.schoolId
                    .trim()
                : (OskSchoolBrandingRegistry.extractSchoolIdFromCode(
                      _courseRepository.progress.oskAccessCode,
                    ) ??
                    '')));

    _state = _state.copyWith(
      isVerifyingPin: true,
      clearErrorMessage: true,
    );
    notifyListeners();

    final OskSchoolPinVerificationResult result = await _pinVerifier(
      schoolId: effectiveSchoolId,
      pin: normalizedInput,
    );

    if (!result.isValid) {
      _state = _state.copyWith(
        isVerifyingPin: false,
        errorMessage: result.errorMessagePl ??
            'Nieprawidłowy Kod / PIN Instruktora.',
      );
      notifyListeners();
      return false;
    }

    _state = _state.copyWith(
      isVerifyingPin: false,
      isUnlocked: true,
      unlockReason: OskInternalExamUnlockReason.instructorPinOverride,
      phase: _state.phase == OskInternalExamPhase.locked
          ? OskInternalExamPhase.preExamRegistration
          : _state.phase,
      clearErrorMessage: true,
    );
    notifyListeners();
    return true;
  }

  /// Waliduje dane identyfikacyjne kursanta przed rozpoczęciem egzaminu.
  static String? validateRegistration({
    required String studentFullName,
    String pkkNumber = '',
  }) {
    final String cleanName = studentFullName.trim();
    if (cleanName.length < 3 || !cleanName.contains(' ')) {
      return 'Podaj pełne Imię i Nazwisko kursanta do protokołu.';
    }
    final String cleanPkk = pkkNumber.replaceAll(RegExp(r'\s+'), '');
    if (cleanPkk.isNotEmpty && !pkkRegExp.hasMatch(cleanPkk)) {
      return 'Numer PKK musi składać się z dokładnie 20 cyfr.';
    }
    return null;
  }

  /// Zapisuje potwierdzone dane kursanta i uruchamia 32-pytaniowy egzamin WORD.
  Future<bool> confirmRegistrationAndStart({
    required String studentFullName,
    String pkkNumber = '',
    String oskSchoolName = '',
    required LicenseCategory category,
    bool strictProctoringEnabled = false,
  }) async {
    if (!_state.isUnlocked) {
      _state = _state.copyWith(
        errorMessage:
            'Egzamin wewnętrzny jest zablokowany. Ukończ 22 moduły lub użyj PIN-u instruktora.',
      );
      notifyListeners();
      return false;
    }

    final String? validationError = validateRegistration(
      studentFullName: studentFullName,
      pkkNumber: pkkNumber,
    );
    if (validationError != null) {
      _state = _state.copyWith(errorMessage: validationError);
      notifyListeners();
      return false;
    }

    final String cleanName = studentFullName.trim();
    final String cleanPkk = pkkNumber.replaceAll(RegExp(r'\s+'), '');
    final String cleanOsk = oskSchoolName.trim();

    await _courseRepository.updateStudentProfile(
      studentFullName: cleanName,
      pkkNumber: cleanPkk,
      oskSchoolName: cleanOsk,
    );

    try {
      final WordExamSheet generatedSheet = await _examGenerator.generateExam(
        category: category,
      );
      if (generatedSheet.totalQuestions == 0) {
        _state = _state.copyWith(
          errorMessage: 'Brak pytań w bazie dla kategorii ${category.code}.',
        );
        notifyListeners();
        return false;
      }

      final QuestionModel firstQuestion = generatedSheet.questions.first;
      final bool firstIsBasic = firstQuestion.isYesNo;
      _currentQuestionElapsedSeconds = 0;
      _integrityGuard.startMonitoring(
        strictProctoringEnabled: strictProctoringEnabled,
        currentQuestionNumber: 1,
      );

      _state = _state.copyWith(
        phase: OskInternalExamPhase.inProgress,
        studentFullName: cleanName,
        pkkNumber: cleanPkk,
        oskSchoolName: cleanOsk,
        category: category,
        sheet: generatedSheet,
        currentQuestionIndex: 0,
        records: const <OskInternalExamQuestionRecord>[],
        isBasicReadingPhase: firstIsBasic,
        remainingSeconds: firstIsBasic
            ? WordExamGenerator.basicTimeSeconds
            : WordExamGenerator.specializedTimeSeconds,
        totalElapsedSeconds: 0,
        clearCompletedAttempt: true,
        clearErrorMessage: true,
      );
      notifyListeners();
      return true;
    } catch (error) {
      _state = _state.copyWith(
        errorMessage: 'Nie udało się wygenerować arkusza egzaminacyjnego: $error',
      );
      notifyListeners();
      return false;
    }
  }

  /// Pozwala kursantowi przejść z fazy czytania (20s) do odpowiedzi (15s) w części podstawowej.
  void skipBasicReadingPhase() {
    if (_state.phase != OskInternalExamPhase.inProgress ||
        !_state.isBasicReadingPhase) {
      return;
    }
    _state = _state.copyWith(
      isBasicReadingPhase: false,
      remainingSeconds: basicAnswerSeconds,
    );
    notifyListeners();
  }

  /// Aktualizuje zegar egzaminacyjny o 1 sekundę (wywoływane przez Timer UI lub testy).
  Future<void> tickSecond() async {
    if (_state.phase != OskInternalExamPhase.inProgress || _state.isSaving) {
      return;
    }

    _currentQuestionElapsedSeconds += 1;
    final int nextRemaining = _state.remainingSeconds - 1;
    final int nextTotalElapsed = _state.totalElapsedSeconds + 1;

    if (nextRemaining > 0) {
      _state = _state.copyWith(
        remainingSeconds: nextRemaining,
        totalElapsedSeconds: nextTotalElapsed,
      );
      notifyListeners();
      return;
    }

    if (_state.isBasicReadingPhase) {
      _state = _state.copyWith(
        isBasicReadingPhase: false,
        remainingSeconds: basicAnswerSeconds,
        totalElapsedSeconds: nextTotalElapsed,
      );
      notifyListeners();
      return;
    }

    _state = _state.copyWith(totalElapsedSeconds: nextTotalElapsed);
    await submitAnswer('');
  }

  /// Zatwierdza odpowiedź kursanta na bieżące pytanie i przechodzi do kolejnego (lub kończy egzamin).
  Future<void> submitAnswer(String selectedAnswer) async {
    if (_state.phase != OskInternalExamPhase.inProgress || _state.isSaving) {
      return;
    }
    final QuestionModel? question = _state.currentQuestion;
    final WordExamSheet? activeSheet = _state.sheet;
    if (question == null || activeSheet == null) {
      return;
    }

    final String normalizedSelected = selectedAnswer.trim();
    final bool isCorrect =
        normalizedSelected.isNotEmpty &&
        normalizedSelected.toLowerCase() ==
            question.correctAnswer.trim().toLowerCase();

    final OskInternalExamQuestionRecord record = OskInternalExamQuestionRecord(
      questionId: question.id,
      officialNumber: question.lp > 0 ? question.lp : (_state.currentQuestionIndex + 1),
      officialQuestionCode: question.id.toString(),
      pointsValue: question.points,
      selectedAnswer: normalizedSelected,
      correctAnswer: question.correctAnswer,
      isCorrect: isCorrect,
      timeSpentSeconds: _currentQuestionElapsedSeconds,
    );

    final List<OskInternalExamQuestionRecord> nextRecords =
        List<OskInternalExamQuestionRecord>.unmodifiable(
      <OskInternalExamQuestionRecord>[..._state.records, record],
    );

    final int nextIndex = _state.currentQuestionIndex + 1;
    if (nextIndex >= activeSheet.questions.length) {
      _state = _state.copyWith(records: nextRecords);
      await finishExam();
      return;
    }

    final QuestionModel nextQuestion = activeSheet.questions[nextIndex];
    final bool nextIsBasic = nextQuestion.isYesNo;
    _currentQuestionElapsedSeconds = 0;
    _integrityGuard.updateCurrentQuestionNumber(nextIndex + 1);

    _state = _state.copyWith(
      currentQuestionIndex: nextIndex,
      records: nextRecords,
      isBasicReadingPhase: nextIsBasic,
      remainingSeconds: nextIsBasic
          ? WordExamGenerator.basicTimeSeconds
          : WordExamGenerator.specializedTimeSeconds,
    );
    notifyListeners();
  }

  /// Automatycznie przerywa egzamin z wynikiem negatywnym po przekroczeniu
  /// limitu opuszczeń okna w trybie rygorystycznym Strażnika Rzetelności.
  Future<OskInternalExamAttemptRecord?> abortDueToIntegrityViolation() async {
    if (_state.phase != OskInternalExamPhase.inProgress || _state.isSaving) {
      return null;
    }
    final String note = _integrityGuard.terminationReason ??
        'Egzamin przerwany automatycznie z powodu naruszenia samodzielności sesji.';
    return finishExam(
      terminatedByIntegrityGuard: true,
      integrityNote: note,
    );
  }

  /// Kończy egzamin (po 32. pytaniu lub po kliknięciu „Zakończ egzamin”)
  /// i trwale zapisuje pełny rekord podejścia w `OskCourseRepository`.
  Future<OskInternalExamAttemptRecord> finishExam({
    bool terminatedByIntegrityGuard = false,
    String integrityNote = '',
  }) async {
    _state = _state.copyWith(isSaving: true);
    notifyListeners();
    _integrityGuard.stopMonitoring();
    final WordExamSheet? activeSheet = _state.sheet;
    final List<QuestionModel> allQuestions =
        activeSheet?.questions ?? const <QuestionModel>[];

    final List<OskInternalExamQuestionRecord> completeRecords =
        <OskInternalExamQuestionRecord>[..._state.records];

    for (int i = completeRecords.length; i < allQuestions.length; i++) {
      final QuestionModel q = allQuestions[i];
      completeRecords.add(
        OskInternalExamQuestionRecord(
          questionId: q.id,
          officialNumber: q.lp > 0 ? q.lp : (i + 1),
          officialQuestionCode: q.id.toString(),
          pointsValue: q.points,
          selectedAnswer: '',
          correctAnswer: q.correctAnswer,
          isCorrect: false,
          timeSpentSeconds: 0,
        ),
      );
    }

    final int finalScore = completeRecords.fold<int>(
      0,
      (int sum, OskInternalExamQuestionRecord r) =>
          sum + (r.isCorrect ? r.pointsValue : 0),
    );
    final DateTime now = _clock();
    final bool isTerminated =
        terminatedByIntegrityGuard || _integrityGuard.wasTerminatedForViolation;
    final String resolvedNote = integrityNote.isNotEmpty
        ? integrityNote
        : (_integrityGuard.terminationReason ?? '');
    final OskInternalExamAttemptRecord attempt = OskInternalExamAttemptRecord(
      attemptId: 'osk_exam_${now.microsecondsSinceEpoch}',
      attemptedAt: now,
      score: finalScore,
      maxScore: activeSheet?.maxPoints ?? WordExamGenerator.maxPoints,
      durationSeconds: _state.totalElapsedSeconds,
      questions: List<OskInternalExamQuestionRecord>.unmodifiable(
        completeRecords,
      ),
      focusLostCount: _integrityGuard.focusLostCount,
      integrityScorePercent: _integrityGuard.integrityScorePercent,
      terminatedByIntegrityGuard: isTerminated,
      integrityNote: resolvedNote,
    );

    await _courseRepository.recordInternalExamAttempt(attempt);
    if (identical(_courseRepository, OskCourseRepository.instance)) {
      unawaited(OskCloudSyncService.instance.syncNow());
    }

    _state = _state.copyWith(
      phase: OskInternalExamPhase.finished,
      records: completeRecords,
      completedAttempt: attempt,
      isSaving: false,
      clearErrorMessage: true,
    );
    notifyListeners();
    return attempt;
  }

  /// Przygotowuje nowe podejście do egzaminu bez utraty danych kursanta.
  void resetForNewAttempt() {
    _currentQuestionElapsedSeconds = 0;
    _integrityGuard.reset();
    _state = _state.copyWith(
      phase: _state.isUnlocked
          ? OskInternalExamPhase.preExamRegistration
          : OskInternalExamPhase.locked,
      clearSheet: true,
      currentQuestionIndex: 0,
      records: const <OskInternalExamQuestionRecord>[],
      isBasicReadingPhase: false,
      remainingSeconds: 0,
      totalElapsedSeconds: 0,
      clearCompletedAttempt: true,
      clearErrorMessage: true,
    );
    notifyListeners();
  }

  /// Buduje raport diagnostyczny błędów według działów tematycznych dla instruktora jazdy.
  List<OskDiagnosticCategorySummary> buildDiagnosticSummary() {
    final WordExamSheet? activeSheet = _state.sheet;
    final OskInternalExamAttemptRecord? attempt = _state.completedAttempt;
    if (activeSheet == null || attempt == null) {
      return const <OskDiagnosticCategorySummary>[];
    }

    final Map<int, QuestionModel> byId = <int, QuestionModel>{
      for (final QuestionModel q in activeSheet.questions) q.id: q,
    };

    final Map<String, ({int total, int correct, int lost})> grouped =
        <String, ({int total, int correct, int lost})>{};

    for (final OskInternalExamQuestionRecord rec in attempt.questions) {
      final QuestionModel? q = byId[rec.questionId];
      final String category = (q?.thematicCategory.trim().isNotEmpty ?? false)
          ? q!.thematicCategory.trim()
          : 'Ogólne przepisy ruchu drogowego';
      final ({int total, int correct, int lost}) prev =
          grouped[category] ?? (total: 0, correct: 0, lost: 0);
      grouped[category] = (
        total: prev.total + 1,
        correct: prev.correct + (rec.isCorrect ? 1 : 0),
        lost: prev.lost + (rec.isCorrect ? 0 : rec.pointsValue),
      );
    }

    final List<OskDiagnosticCategorySummary> summaries = grouped.entries
        .map(
          (MapEntry<String, ({int total, int correct, int lost})> e) =>
              OskDiagnosticCategorySummary(
            categoryName: e.key,
            totalQuestions: e.value.total,
            correctAnswers: e.value.correct,
            lostPoints: e.value.lost,
          ),
        )
        .toList()
      ..sort(
        (OskDiagnosticCategorySummary a, OskDiagnosticCategorySummary b) =>
            b.lostPoints.compareTo(a.lostPoints),
      );

    return List<OskDiagnosticCategorySummary>.unmodifiable(summaries);
  }
}
