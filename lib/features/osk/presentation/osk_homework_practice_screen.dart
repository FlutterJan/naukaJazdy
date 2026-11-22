import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_instructor_assignments_service.dart';
import 'package:nauka_jazdy/features/signs/widgets/related_road_signs_strip.dart';
import 'package:nauka_jazdy/shared/widgets/answer_buttons.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:nauka_jazdy/shared/widgets/explanation_card.dart';

/// Ekran rozwiązywania zdalnego zadania treningowego zleconego przez instruktora OSK.
class OskHomeworkPracticeScreen extends ConsumerStatefulWidget {
  final OskInstructorAssignment assignment;
  final OskInstructorAssignmentsService? assignmentsService;
  final QuestionRepository? questionRepository;

  const OskHomeworkPracticeScreen({
    super.key,
    required this.assignment,
    this.assignmentsService,
    this.questionRepository,
  });

  @override
  ConsumerState<OskHomeworkPracticeScreen> createState() =>
      _OskHomeworkPracticeScreenState();
}

class _OskHomeworkPracticeScreenState
    extends ConsumerState<OskHomeworkPracticeScreen> {
  late final OskInstructorAssignmentsService _assignmentsService;
  late final QuestionRepository _questionRepository;

  List<QuestionModel> _questions = const <QuestionModel>[];
  bool _isLoading = true;
  int _currentIndex = 0;
  final Map<int, int> _selectedAnswers = <int, int>{};

  @override
  void initState() {
    super.initState();
    _assignmentsService =
        widget.assignmentsService ?? OskInstructorAssignmentsService.instance;
    _questionRepository =
        widget.questionRepository ?? QuestionRepository.instance;
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    if (!_questionRepository.isInitialized) {
      await _questionRepository.ensureInitialized();
    }
    final String licenseCode =
        ref.read(appSettingsProvider).licenseCategory.code;

    final List<QuestionModel> collected = <QuestionModel>[];
    final Set<int> seenIds = <int>{};

    for (final int catIndex in widget.assignment.categoryIndices) {
      final int zeroBasedIndex = (catIndex - 1).clamp(0, 21);
      final List<QuestionModel> catQuestions =
          _questionRepository.getQuestionsForThematicCategory(
        zeroBasedIndex,
        licenseCode,
      );
      for (final QuestionModel q in catQuestions) {
        if (seenIds.add(q.id)) {
          collected.add(q);
        }
      }
    }

    if (collected.isEmpty) {
      collected.addAll(
        _questionRepository.getAllQuestionsForLicense(licenseCode),
      );
    }

    final int targetCount = widget.assignment.targetQuestionCount;
    final List<QuestionModel> selected = collected.length <= targetCount
        ? collected
        : collected.take(targetCount).toList(growable: false);

    if (!mounted) return;
    setState(() {
      _questions = selected;
      _isLoading = false;
    });
  }

  bool _isAnswerCorrect(QuestionModel q, int selectedOption) {
    final String normalized = q.correctAnswer.trim().toUpperCase();
    if (normalized == 'TAK' || normalized == 'YES') return selectedOption == 2;
    if (normalized == 'NIE' || normalized == 'NO') return selectedOption == 1;
    if (normalized == 'A') return selectedOption == 1;
    if (normalized == 'B') return selectedOption == 2;
    if (normalized == 'C') return selectedOption == 3;
    return false;
  }

  void _handleSelectOption(int optionValue) {
    if (_questions.isEmpty) return;
    final QuestionModel question = _questions[_currentIndex];
    if (_selectedAnswers.containsKey(question.id)) return;

    final bool isCorrect = _isAnswerCorrect(question, optionValue);
    setState(() {
      _selectedAnswers[question.id] = optionValue;
    });

    _assignmentsService.recordQuestionAnswer(
      assignmentId: widget.assignment.id,
      questionId: question.id,
      isCorrect: isCorrect,
    );
  }

  void _goNext() {
    HapticService.lightImpact();
    if (_currentIndex + 1 < _questions.length) {
      setState(() {
        _currentIndex++;
      });
    } else {
      final OskInstructorAssignment? current =
          _assignmentsService.assignments.cast<OskInstructorAssignment?>().firstWhere(
                (OskInstructorAssignment? a) => a?.id == widget.assignment.id,
                orElse: () => null,
              );
      if (current != null && !current.isCompleted) {
        final int correct = _selectedAnswers.entries.where((MapEntry<int, int> e) {
          final QuestionModel? q = _questions
              .cast<QuestionModel?>()
              .firstWhere((QuestionModel? item) => item?.id == e.key, orElse: () => null);
          return q != null && _isAnswerCorrect(q, e.value);
        }).length;
        _assignmentsService.completeAssignment(
          assignmentId: widget.assignment.id,
          correctCount: correct,
          answeredCount: _questions.length,
        );
      }
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final String langCode = ref.watch(appSettingsProvider).language.code;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.card,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Zadanie od: ${widget.assignment.instructorName}',
              style: AppTypography.titleSmall.copyWith(color: colors.textPrimary),
            ),
            Text(
              widget.assignment.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
        actions: <Widget>[
          if (_questions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_currentIndex + 1} / ${_questions.length}',
                    style: AppTypography.labelMedium.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _questions.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Brak pytań w wybranym dziale dla aktualnej kategorii.',
                      style: AppTypography.bodyLarge
                          .copyWith(color: colors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : _buildQuestionBody(context, colors, langCode),
    );
  }

  Widget _buildQuestionBody(
    BuildContext context,
    AppColorExtension colors,
    String langCode,
  ) {
    final QuestionModel question = _questions[_currentIndex];
    final int? selectedOption = _selectedAnswers[question.id];
    final bool hasAnswered = selectedOption != null;
    final List<String> abcOptions = question.getAnswers(langCode);
    final bool isAbc = abcOptions.isNotEmpty;
    final String explanation = question.explanationPl;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: Column(
          children: <Widget>[
            LinearProgressIndicator(
              value: (_currentIndex + 1) / _questions.length,
              backgroundColor: colors.border,
              color: colors.primary,
              minHeight: 4,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (question.mediaType != MediaType.none &&
                        question.mediaFileName.isNotEmpty) ...<Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: ExamMediaViewer(
                          mediaFileName: question.mediaFileName,
                          mediaType: question.mediaType,
                          autoPlay: true,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Text(
                      question.getQuestion(langCode),
                      style: AppTypography.titleLarge.copyWith(
                        color: colors.textPrimary,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (isAbc)
                      AbcAnswerList(
                        options: abcOptions,
                        selectedValue: selectedOption,
                        correctAnswer: question.correctAnswer,
                        mode: AnswerMode.study,
                        onSelected: _handleSelectOption,
                      )
                    else
                      YesNoAnswerBar(
                        selectedValue: selectedOption,
                        correctAnswer: question.correctAnswer,
                        mode: AnswerMode.study,
                        onSelected: _handleSelectOption,
                      ),
                    if (hasAnswered) ...<Widget>[
                      const SizedBox(height: 16),
                      if (explanation.isNotEmpty)
                        ExamExplanationCard(
                          isVisible: true,
                          isCorrect: _isAnswerCorrect(question, selectedOption),
                          points: question.points,
                          correctAnswerLabel: question.correctAnswer,
                          explanationPl: explanation,
                          languageCode: langCode,
                        ),
                      const SizedBox(height: 12),
                      RelatedRoadSignsStrip.fromQuestion(
                        question: question,
                        languageCode: langCode,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: BoxDecoration(
                color: colors.card,
                border: Border(top: BorderSide(color: colors.border)),
              ),
              child: Row(
                children: <Widget>[
                  Text(
                    'Postęp zadania: ${_selectedAnswers.length}/${_questions.length}',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    key: const Key('osk_homework_next_button'),
                    onPressed: hasAnswered ? _goNext : null,
                    icon: Icon(
                      _currentIndex + 1 < _questions.length
                          ? Icons.arrow_forward_rounded
                          : Icons.check_circle_rounded,
                      size: 18,
                    ),
                    label: Text(
                      _currentIndex + 1 < _questions.length
                          ? 'Następne pytanie'
                          : 'Zakończ i wyślij wynik',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
