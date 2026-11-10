import 'package:flutter/foundation.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Gotowe przyciski szybkich pytań (Quick Prompts) w czacie Wirtualnego AI Instruktora WORD.
enum AiQuickPrompt {
  simpleExplanation('Wytłumacz mi to prostymi słowami'),
  trafficCodeArticle('Jaki artykuł Kodeksu Drogowego o tym mówi?'),
  examTrapsAdvice('Na co uważać w podobnych pytaniach na egzaminie?');

  final String keyPl;

  const AiQuickPrompt(this.keyPl);

  String localizedLabel({AppLanguage? language}) => T.t(keyPl, language: language);
}

/// Źródło wygenerowanej odpowiedzi AI Instruktora.
enum AiResponseSource {
  offlineRuleEngine,
  geminiOnline,
}

/// Pełny kontekst pytania egzaminacyjnego przekazywany automatycznie do AI Instruktora.
@immutable
class AiQuestionContext {
  final int? questionId;
  final String questionText;
  final bool isYesNo;
  final List<String> answerOptions;
  final String correctAnswer;
  final String? userAnswer;
  final int points;
  final String thematicCategory;
  final String explanationPl;
  final String languageCode;
  final String? licenseCode;
  final String? questionTextPl;
  final List<String> optionsPl;

  const AiQuestionContext({
    this.questionId,
    required this.questionText,
    required this.isYesNo,
    required this.answerOptions,
    required this.correctAnswer,
    this.userAnswer,
    this.points = 2,
    required this.thematicCategory,
    required this.explanationPl,
    this.languageCode = 'pl',
    this.licenseCode,
    this.questionTextPl,
    this.optionsPl = const <String>[],
  });

  /// Tworzy pełny kontekst bezpośrednio z [QuestionModel] (np. z Trybu Nauki).
  factory AiQuestionContext.fromQuestionModel(
    QuestionModel model, {
    required String languageCode,
    String? userAnswer,
    String? licenseCode,
  }) {
    final String normalizedLang = QuestionModel.normalizeLangCode(languageCode);
    final List<String> localizedOptions = model.isYesNo
        ? <String>[
            T.t('Tak', language: AppLanguage.fromCode(normalizedLang)),
            T.t('Nie', language: AppLanguage.fromCode(normalizedLang)),
          ]
        : model.getAnswers(normalizedLang);

    final List<String> plOptions = model.isYesNo
        ? const <String>['Tak', 'Nie']
        : model.getAnswers('pl');

    return AiQuestionContext(
      questionId: model.id,
      questionText: model.getQuestion(normalizedLang),
      isYesNo: model.isYesNo,
      answerOptions: List<String>.unmodifiable(localizedOptions),
      correctAnswer: model.correctAnswer.trim(),
      userAnswer: userAnswer?.trim().isEmpty == true ? null : userAnswer?.trim(),
      points: model.points,
      thematicCategory: model.thematicCategory.trim(),
      explanationPl: model.explanationPl.trim(),
      languageCode: normalizedLang,
      licenseCode: licenseCode,
      questionTextPl: model.getQuestion('pl'),
      optionsPl: List<String>.unmodifiable(plOptions),
    );
  }

  /// Tworzy pełny kontekst z rekordu wyników egzaminu WORD oraz opcjonalnego [QuestionModel].
  factory AiQuestionContext.fromExamResult(
    Map<String, dynamic> result, {
    required String languageCode,
    QuestionModel? model,
    String? licenseCode,
  }) {
    final String normalizedLang = QuestionModel.normalizeLangCode(languageCode);
    final AppLanguage lang = AppLanguage.fromCode(normalizedLang);
    final String rawUser = result['userAnswer']?.toString().trim() ?? '';
    final String rawCorrect =
        model?.correctAnswer.trim() ?? (result['correctAnswer']?.toString().trim() ?? '');

    if (model != null) {
      return AiQuestionContext.fromQuestionModel(
        model,
        languageCode: normalizedLang,
        userAnswer: rawUser.isEmpty ? null : rawUser,
        licenseCode: licenseCode,
      );
    }

    final int? parsedId = int.tryParse(result['questionId']?.toString().trim() ?? '');
    final int pointsPossible =
        int.tryParse(result['pointsPossible']?.toString().trim() ?? '') ??
            int.tryParse(result['points']?.toString().trim() ?? '') ??
            2;
    final String normCorrect = normalizeChoiceToken(rawCorrect) ?? '';
    final bool yesNo = normCorrect == 'TAK' || normCorrect == 'NIE';

    final List<String> resolvedOptions;
    if (yesNo) {
      resolvedOptions = <String>[
        T.t('Tak', language: lang),
        T.t('Nie', language: lang),
      ];
    } else if (result['answers'] is List) {
      resolvedOptions = (result['answers'] as List)
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(growable: false);
    } else {
      resolvedOptions = <String>[
        if ((result['answerA']?.toString().trim() ?? '').isNotEmpty)
          result['answerA'].toString().trim(),
        if ((result['answerB']?.toString().trim() ?? '').isNotEmpty)
          result['answerB'].toString().trim(),
        if ((result['answerC']?.toString().trim() ?? '').isNotEmpty)
          result['answerC'].toString().trim(),
      ];
    }

    final String category =
        (result['thematicCategory']?.toString().trim() ?? '').isNotEmpty
            ? result['thematicCategory'].toString().trim()
            : 'Pozostałe przepisy';

    return AiQuestionContext(
      questionId: parsedId,
      questionText: result['questionText']?.toString().trim() ?? '',
      isYesNo: yesNo,
      answerOptions: List<String>.unmodifiable(resolvedOptions),
      correctAnswer: rawCorrect,
      userAnswer: rawUser.isEmpty ? null : rawUser,
      points: pointsPossible.clamp(1, 3),
      thematicCategory: category,
      explanationPl: result['explanation']?.toString().trim() ?? '',
      languageCode: normalizedLang,
      licenseCode: licenseCode,
      questionTextPl: result['questionText']?.toString().trim(),
      optionsPl: yesNo
          ? const <String>['Tak', 'Nie']
          : List<String>.unmodifiable(resolvedOptions),
    );
  }

  AppLanguage get appLanguage => AppLanguage.fromCode(languageCode);

  /// Ujednolicone warianty odpowiedzi z etykietami (`Tak`/`Nie` lub `A`/`B`/`C`).
  List<({String key, String label, String text})> get labeledOptions {
    if (isYesNo) {
      final String yesText =
          answerOptions.isNotEmpty ? answerOptions[0] : T.t('Tak', language: appLanguage);
      final String noText =
          answerOptions.length > 1 ? answerOptions[1] : T.t('Nie', language: appLanguage);
      return <({String key, String label, String text})>[
        (key: 'TAK', label: 'Tak', text: yesText),
        (key: 'NIE', label: 'Nie', text: noText),
      ];
    }
    const List<String> letters = <String>['A', 'B', 'C'];
    final int count = answerOptions.length < letters.length
        ? answerOptions.length
        : letters.length;
    return <({String key, String label, String text})>[
      for (int i = 0; i < count; i++)
        (key: letters[i], label: letters[i], text: answerOptions[i]),
    ];
  }

  /// Czytelny opis poprawnej odpowiedzi (np. `A — Treść wariantu` lub `Tak`).
  String get correctAnswerDisplay {
    final String? normalized = normalizeChoiceToken(correctAnswer);
    if (normalized == null) return correctAnswer;
    for (final opt in labeledOptions) {
      if (opt.key == normalized) {
        if (isYesNo) return opt.text;
        return opt.text.isEmpty ? opt.label : '${opt.label}: ${opt.text}';
      }
    }
    return correctAnswer;
  }

  /// Czy użytkownik udzielił już odpowiedzi i czy była poprawna (`null`, gdy brak odpowiedzi).
  bool? get didUserAnswerCorrectly {
    final String? normUser = normalizeChoiceToken(userAnswer ?? '');
    final String? normCorrect = normalizeChoiceToken(correctAnswer);
    if (normUser == null || normCorrect == null) return null;
    return normUser == normCorrect;
  }

  /// Czytelna etykieta odpowiedzi użytkownika (albo `null`, jeśli nie odpowiedział).
  String? get userAnswerDisplay {
    final raw = userAnswer?.trim() ?? '';
    if (raw.isEmpty) return null;
    final String? normalized = normalizeChoiceToken(raw);
    if (normalized == null) {
      return T.t('Brak', language: appLanguage);
    }
    for (final opt in labeledOptions) {
      if (opt.key == normalized) {
        if (isYesNo) return opt.text;
        return opt.text.isEmpty ? opt.label : '${opt.label}: ${opt.text}';
      }
    }
    return raw;
  }

  /// Normalizuje dowolną odpowiedź (`Tak`/`Yes`/`Tak`, `A`/`B`/`C`) do kanonicznego tokena.
  static String? normalizeChoiceToken(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final String lower = trimmed.toLowerCase();
    if (lower == 'brak' ||
        lower == 'none' ||
        lower == 'keine' ||
        lower == 'немає') {
      return null;
    }
    if (lower == 'tak' || lower == 'yes' || lower == 'ja' || lower == 'так') {
      return 'TAK';
    }
    if (lower == 'nie' || lower == 'no' || lower == 'nein' || lower == 'ні') {
      return 'NIE';
    }
    final String upper = trimmed.toUpperCase();
    if (upper == 'A' || upper == 'B' || upper == 'C') {
      return upper;
    }
    return upper;
  }
}

/// Wynik zapytania do [AiInstructorService].
@immutable
class AiInstructorReply {
  final String text;
  final AiResponseSource source;
  final String? citedLaw;
  final List<String> detectedSignCodes;
  final DateTime createdAt;

  const AiInstructorReply({
    required this.text,
    required this.source,
    this.citedLaw,
    this.detectedSignCodes = const <String>[],
    required this.createdAt,
  });
}

/// Pojedyncza wiadomość w czacie z Wirtualnym AI Instruktorem WORD.
@immutable
class AiChatMessage {
  final String id;
  final bool isUser;
  final String text;
  final AiResponseSource? source;
  final String? citedLaw;
  final List<String> detectedSignCodes;
  final DateTime timestamp;
  final bool isError;

  const AiChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    this.source,
    this.citedLaw,
    this.detectedSignCodes = const <String>[],
    required this.timestamp,
    this.isError = false,
  });
}
