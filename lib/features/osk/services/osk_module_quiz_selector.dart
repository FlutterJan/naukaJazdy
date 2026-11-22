import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/signs/services/question_sign_linker_service.dart';

/// Wynik punktowy pytania ocenionego pod kątem trafności dla konkretnego modułu OSK.
@immutable
class OskScoredQuizQuestion {
  final QuestionModel question;
  final int totalScore;
  final List<String> matchedSignCodes;
  final List<String> matchedKeywords;
  final bool isUnseenOrWrong;
  final bool isWrongHistory;
  final bool isExcluded;

  const OskScoredQuizQuestion({
    required this.question,
    required this.totalScore,
    required this.matchedSignCodes,
    required this.matchedKeywords,
    required this.isUnseenOrWrong,
    required this.isWrongHistory,
    required this.isExcluded,
  });
}

/// Grupa błędnych pytań przypisana do konkretnego slajdu wykładowego modułu OSK.
@immutable
class OskMistakeTopicGroup {
  final int slideIndex;
  final OskLessonSlide slide;
  final List<QuestionModel> questions;

  const OskMistakeTopicGroup({
    required this.slideIndex,
    required this.slide,
    required this.questions,
  });
}

/// Czysty serwis precyzyjnego doboru pytań do testów kontrolnych modułów OSK.
///
/// Punktacja pytań z działów `module.relatedThematicCategoryIndices`:
/// - `+10 pkt` za dopasowanie kodu znaku ze slajdów modułu (przez [QuestionSignLinkerService]),
/// - `+5 pkt` za obecność słów kluczowych modułu (`topicKeywordsPl`) w treści pytania lub wyjaśnieniu,
/// - `+3 pkt` jeśli kursant wcześniej nie rozwiązywał pytania (`unseen`) lub popełnił w nim błąd.
class OskModuleQuizSelector {
  const OskModuleQuizSelector._();

  static const int defaultQuestionCount = 12;
  static const int signCodeMatchWeight = 10;
  static const int keywordMatchWeight = 5;
  static const int unseenOrWrongWeight = 3;

  /// Dobiera [count] najlepiej dopasowanych pytań do [module].
  static List<QuestionModel> selectQuestionsForModule({
    required OskModule module,
    required QuestionRepository questionRepository,
    required ProgressRepository progressRepository,
    required String licenseCode,
    QuestionSignLinkerService? signLinkerService,
    int count = defaultQuestionCount,
    Set<int> excludeQuestionIds = const <int>{},
    math.Random? random,
  }) {
    if (count <= 0) {
      return const <QuestionModel>[];
    }

    final math.Random rng = random ?? math.Random();
    final QuestionSignLinkerService linker =
        signLinkerService ?? QuestionSignLinkerService.instance;
    final LinkedHashMap<int, QuestionModel> poolById =
        LinkedHashMap<int, QuestionModel>();

    void addAllUnique(Iterable<QuestionModel> items) {
      for (final QuestionModel item in items) {
        poolById.putIfAbsent(item.id, () => item);
      }
    }

    for (final int categoryIndex in module.relatedThematicCategoryIndices) {
      addAllUnique(
        questionRepository.getQuestionsForThematicCategory(
          categoryIndex,
          licenseCode,
        ),
      );
    }

    if (poolById.length < count) {
      for (final int categoryIndex in module.relatedThematicCategoryIndices) {
        addAllUnique(
          questionRepository.getAllQuestionsForThematicCategory(categoryIndex),
        );
      }
    }

    if (poolById.length < count) {
      addAllUnique(questionRepository.getAllQuestionsForLicense(licenseCode));
    }

    if (poolById.length < count) {
      addAllUnique(questionRepository.allQuestions);
    }

    if (poolById.isEmpty) {
      return const <QuestionModel>[];
    }

    final Set<String> moduleSignCodes = module.relatedSignCodes
        .map((String c) => c.trim().toUpperCase())
        .where((String c) => c.isNotEmpty)
        .toSet();
    final List<String> normalizedKeywords = _normalizeKeywords(
      module.topicKeywordsPl,
    );

    final List<OskScoredQuizQuestion> scored = poolById.values
        .map(
          (QuestionModel question) => _scoreCandidate(
            question: question,
            moduleSignCodes: moduleSignCodes,
            normalizedKeywords: normalizedKeywords,
            progressRepository: progressRepository,
            licenseCode: licenseCode,
            signLinkerService: linker,
            isExcluded: excludeQuestionIds.contains(question.id),
          ),
        )
        .toList(growable: false);

    // Najpierw tasujemy, aby w ramach identycznego wyniku punktowego kolejność była losowa.
    final List<OskScoredQuizQuestion> shuffled =
        List<OskScoredQuizQuestion>.from(scored)..shuffle(rng);

    shuffled.sort((OskScoredQuizQuestion a, OskScoredQuizQuestion b) {
      // 1. Pytania spoza poprzedniego podejścia mają pierwszeństwo przed powtórzonymi.
      if (a.isExcluded != b.isExcluded) {
        return a.isExcluded ? 1 : -1;
      }
      // 2. Wyższy wynik punktowy trafności dla modułu (+10 znak, +5 słowo, +3 status).
      if (a.totalScore != b.totalScore) {
        return b.totalScore.compareTo(a.totalScore);
      }
      // 3. W ramach tej samej punktacji priorytet dla historii błędów.
      if (a.isWrongHistory != b.isWrongHistory) {
        return a.isWrongHistory ? -1 : 1;
      }
      // 4. Więcej dopasowanych znaków/słów kluczowych.
      final int detailCountA =
          a.matchedSignCodes.length + a.matchedKeywords.length;
      final int detailCountB =
          b.matchedSignCodes.length + b.matchedKeywords.length;
      return detailCountB.compareTo(detailCountA);
    });

    return List<QuestionModel>.unmodifiable(
      shuffled.take(count).map((OskScoredQuizQuestion s) => s.question),
    );
  }

  /// Oblicza szczegółową punktację trafności pojedynczego pytania dla [module].
  static OskScoredQuizQuestion scoreQuestionForModule({
    required OskModule module,
    required QuestionModel question,
    required ProgressRepository progressRepository,
    required String licenseCode,
    QuestionSignLinkerService? signLinkerService,
    bool isExcluded = false,
  }) {
    final Set<String> moduleSignCodes = module.relatedSignCodes
        .map((String c) => c.trim().toUpperCase())
        .where((String c) => c.isNotEmpty)
        .toSet();
    final List<String> normalizedKeywords = _normalizeKeywords(
      module.topicKeywordsPl,
    );
    return _scoreCandidate(
      question: question,
      moduleSignCodes: moduleSignCodes,
      normalizedKeywords: normalizedKeywords,
      progressRepository: progressRepository,
      licenseCode: licenseCode,
      signLinkerService: signLinkerService ?? QuestionSignLinkerService.instance,
      isExcluded: isExcluded,
    );
  }

  /// Znajduje indeks slajdu w [module.slides], który najlepiej odpowiada tematowi [question].
  static int findBestMatchingSlideIndex({
    required OskModule module,
    required QuestionModel question,
    QuestionSignLinkerService? signLinkerService,
  }) {
    if (module.slides.isEmpty) {
      return 0;
    }

    final QuestionSignLinkerService linker =
        signLinkerService ?? QuestionSignLinkerService.instance;
    final Set<String> questionSignCodes = linker
        .findRelatedSignsForQuestion(question)
        .map((RoadSignModel s) => s.code.trim().toUpperCase())
        .toSet();

    final String questionCorpus = _buildQuestionSearchCorpus(question);

    int bestIndex = 0;
    int bestScore = -1;

    for (int i = 0; i < module.slides.length; i++) {
      final OskLessonSlide slide = module.slides[i];
      int score = 0;

      for (final String rawCode in slide.relatedSignCodes) {
        if (questionSignCodes.contains(rawCode.trim().toUpperCase())) {
          score += 12;
        }
      }

      final Set<String> slideTokens = _extractMeaningfulTokens(
        '${slide.titlePl} ${slide.keyRuleHighlightPl}',
      );
      for (final String token in slideTokens) {
        if (questionCorpus.contains(token)) {
          score += 3;
        }
      }

      final Set<String> bodyTokens = _extractMeaningfulTokens(
        slide.bodyParagraphsPl.join(' '),
      );
      for (final String token in bodyTokens) {
        if (questionCorpus.contains(token)) {
          score += 1;
        }
      }

      if (score > bestScore) {
        bestScore = score;
        bestIndex = i;
      }
    }

    return bestIndex;
  }

  /// Grupuje błędne pytania według najlepiej dopasowanych slajdów modułu.
  static List<OskMistakeTopicGroup> buildMistakeTopicBreakdown({
    required OskModule module,
    required List<QuestionModel> wrongQuestions,
    QuestionSignLinkerService? signLinkerService,
  }) {
    if (module.slides.isEmpty || wrongQuestions.isEmpty) {
      return const <OskMistakeTopicGroup>[];
    }

    final Map<int, List<QuestionModel>> grouped = <int, List<QuestionModel>>{};
    for (final QuestionModel question in wrongQuestions) {
      final int slideIndex = findBestMatchingSlideIndex(
        module: module,
        question: question,
        signLinkerService: signLinkerService,
      );
      grouped.putIfAbsent(slideIndex, () => <QuestionModel>[]).add(question);
    }

    final List<int> sortedIndices = grouped.keys.toList()..sort();
    return List<OskMistakeTopicGroup>.unmodifiable(
      sortedIndices.map(
        (int index) => OskMistakeTopicGroup(
          slideIndex: index,
          slide: module.slides[index],
          questions: List<QuestionModel>.unmodifiable(grouped[index]!),
        ),
      ),
    );
  }

  static OskScoredQuizQuestion _scoreCandidate({
    required QuestionModel question,
    required Set<String> moduleSignCodes,
    required List<String> normalizedKeywords,
    required ProgressRepository progressRepository,
    required String licenseCode,
    required QuestionSignLinkerService signLinkerService,
    required bool isExcluded,
  }) {
    int totalScore = 0;

    // 1. +10 pkt za dopasowanie kodu znaku ze slajdów modułu przez QuestionSignLinkerService.
    final List<String> matchedSignCodes = <String>[];
    if (moduleSignCodes.isNotEmpty) {
      final List<RoadSignModel> linkedSigns =
          signLinkerService.findRelatedSignsForQuestion(question);
      for (final RoadSignModel sign in linkedSigns) {
        final String code = sign.code.trim().toUpperCase();
        if (moduleSignCodes.contains(code)) {
          matchedSignCodes.add(code);
        }
      }
      if (matchedSignCodes.isNotEmpty) {
        totalScore += signCodeMatchWeight;
      }
    }

    // 2. +5 pkt za obecność słów kluczowych modułu w treści pytania lub wyjaśnieniu.
    final List<String> matchedKeywords = <String>[];
    if (normalizedKeywords.isNotEmpty) {
      final String corpus = _buildQuestionSearchCorpus(question);
      for (final String keyword in normalizedKeywords) {
        if (corpus.contains(keyword)) {
          matchedKeywords.add(keyword);
        }
      }
      if (matchedKeywords.isNotEmpty) {
        totalScore += keywordMatchWeight;
      }
    }

    // 3. +3 pkt jeśli kursant nie rozwiązywał pytania lub popełnił w nim błąd.
    final QuestionProgress progress = progressRepository.getQuestionProgress(
      licenseCode,
      question.id,
    );
    final bool isWrongHistory =
        progress.status == QuestionStatus.wrong || progress.mistakeCount > 0;
    final bool isUnseenOrWrong =
        isWrongHistory || progress.status == QuestionStatus.unseen;
    if (isUnseenOrWrong) {
      totalScore += unseenOrWrongWeight;
    }

    return OskScoredQuizQuestion(
      question: question,
      totalScore: totalScore,
      matchedSignCodes: List<String>.unmodifiable(matchedSignCodes),
      matchedKeywords: List<String>.unmodifiable(matchedKeywords),
      isUnseenOrWrong: isUnseenOrWrong,
      isWrongHistory: isWrongHistory,
      isExcluded: isExcluded,
    );
  }

  static List<String> _normalizeKeywords(List<String> rawKeywords) {
    final Set<String> seen = <String>{};
    final List<String> normalized = <String>[];
    for (final String raw in rawKeywords) {
      final String cleaned = raw.trim().toLowerCase();
      if (cleaned.isNotEmpty && seen.add(cleaned)) {
        normalized.add(cleaned);
      }
    }
    return normalized;
  }

  static String _buildQuestionSearchCorpus(QuestionModel question) {
    final StringBuffer buffer = StringBuffer()
      ..write(question.getQuestion('pl').toLowerCase())
      ..write(' ')
      ..write(question.explanationPl.toLowerCase());
    final List<String> plAnswers = question.getAnswers('pl');
    if (plAnswers.isNotEmpty) {
      buffer
        ..write(' ')
        ..write(plAnswers.join(' ').toLowerCase());
    }
    return buffer.toString();
  }

  static Set<String> _extractMeaningfulTokens(String raw) {
    final RegExp wordRegex = RegExp(r'[a-ząćęłńóśźż0-9]{4,}', caseSensitive: false);
    final Set<String> tokens = <String>{};
    for (final Match match in wordRegex.allMatches(raw.toLowerCase())) {
      final String word = match.group(0) ?? '';
      if (word.length >= 5) {
        // Przycięcie końcówek fleksyjnych dla lepszego dopasowania polskich wyrazów.
        tokens.add(word.substring(0, math.min(word.length, 6)));
      } else if (word.length >= 4) {
        tokens.add(word);
      }
    }
    return tokens;
  }
}
