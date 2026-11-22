import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:nauka_jazdy/core/localization/app_localizations.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/explanation_translator_service.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';

/// Kontrakt backendu syntezy mowy (Natywny MethodChannel lub atrapa w testach).
abstract interface class QuestionTtsBackend {
  Future<bool> speak(
    String text, {
    required String localeTag,
    VoidCallback? onCompleted,
    VoidCallback? onCancelled,
    VoidCallback? onError,
  });

  Future<void> stop();
}

/// Domyślna implementacja wykorzystująca natywny silnik TTS (AVSpeechSynthesizer / Android TTS).
class MethodChannelQuestionTtsBackend implements QuestionTtsBackend {
  static const String channelName = 'nauka_jazdy/tts';

  final MethodChannel _channel;
  VoidCallback? _onCompleted;
  VoidCallback? _onCancelled;
  VoidCallback? _onError;
  bool _handlerAttached = false;

  MethodChannelQuestionTtsBackend({
    MethodChannel channel = const MethodChannel(channelName),
  }) : _channel = channel;

  void _ensureHandler() {
    if (_handlerAttached) return;
    _handlerAttached = true;
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onCompleted':
          _onCompleted?.call();
        case 'onCancelled':
          _onCancelled?.call();
        case 'onError':
          _onError?.call();
      }
    });
  }

  @override
  Future<bool> speak(
    String text, {
    required String localeTag,
    VoidCallback? onCompleted,
    VoidCallback? onCancelled,
    VoidCallback? onError,
  }) async {
    _ensureHandler();
    _onCompleted = onCompleted;
    _onCancelled = onCancelled;
    _onError = onError;
    try {
      final result = await _channel.invokeMethod<bool>('speak', <String, Object>{
        'text': text,
        'language': localeTag,
      });
      return result ?? true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> stop() async {
    _onCompleted = null;
    _onCancelled = null;
    _onError = null;
    try {
      await _channel.invokeMethod<bool>('stop');
    } on MissingPluginException {
      // Ignorujemy brak natywnego kanału w środowisku testowym / headless.
    } on PlatformException {
      // Ignorujemy błędy platformowe przy zatrzymywaniu.
    }
  }
}

/// Serwis lektora audio odczytujący treść pytania, opcje odpowiedzi
/// oraz wyjaśnienie merytoryczne po udzieleniu odpowiedzi.
class QuestionTtsService {
  static final QuestionTtsService instance = QuestionTtsService._internal();

  QuestionTtsService._internal()
      : _backend = MethodChannelQuestionTtsBackend();

  @visibleForTesting
  QuestionTtsService.withBackend(QuestionTtsBackend backend)
      : _backend = backend;

  QuestionTtsBackend _backend;
  int _generation = 0;

  final ValueNotifier<bool> _isSpeaking = ValueNotifier<bool>(false);
  final ValueNotifier<String?> _activeKey = ValueNotifier<String?>(null);

  ValueListenable<bool> get isSpeakingListenable => _isSpeaking;
  ValueListenable<String?> get activeKeyListenable => _activeKey;

  bool get isSpeaking => _isSpeaking.value;
  String? get activeKey => _activeKey.value;

  @visibleForTesting
  void setBackendForTesting(QuestionTtsBackend? backend) {
    _backend = backend ?? MethodChannelQuestionTtsBackend();
  }

  /// Mapuje język aplikacji na kod lokalizacji BCP-47 dla silnika TTS.
  static String localeTagFor(AppLanguage language) {
    return switch (language) {
      AppLanguage.pl => 'pl-PL',
      AppLanguage.en => 'en-US',
      AppLanguage.de => 'de-DE',
      AppLanguage.uk => 'uk-UA',
    };
  }

  /// Buduje czytelny tekst do odczytania przez lektora w wybranym języku.
  static Future<String> buildQuestionSpeechText({
    required String questionText,
    required bool isYesNo,
    required List<String> answers,
    required AppLanguage language,
    bool includeExplanation = false,
    String? correctAnswer,
    String? explanationPl,
    http.Client? httpClient,
  }) async {
    final buffer = StringBuffer();
    final trimmedQuestion = questionText.trim();
    if (trimmedQuestion.isNotEmpty) {
      buffer.write(_ensureSentenceEnd(trimmedQuestion));
    }

    if (isYesNo) {
      buffer.write(' ');
      buffer.write(
        T.tf(
          'Możliwe odpowiedzi: {yes} lub {no}.',
          <String, Object?>{
            'yes': T.t('Tak', language: language),
            'no': T.t('Nie', language: language),
          },
          language: language,
        ),
      );
    } else if (answers.isNotEmpty) {
      const letters = <String>['A', 'B', 'C'];
      final answerWord = T.t('Odpowiedź', language: language);
      for (int i = 0; i < answers.length && i < letters.length; i++) {
        final opt = answers[i].trim();
        if (opt.isEmpty) continue;
        buffer.write(' ');
        buffer.write('$answerWord ${letters[i]}: ${_ensureSentenceEnd(opt)}');
      }
    }

    if (includeExplanation) {
      final rawCorrect = (correctAnswer ?? '').trim();
      if (rawCorrect.isNotEmpty) {
        final localizedCorrect = (rawCorrect == 'Tak' || rawCorrect == 'Nie')
            ? T.t(rawCorrect, language: language)
            : rawCorrect;
        buffer.write(' ');
        buffer.write(
          '${T.t('Poprawna odpowiedź:', language: language)} '
          '${_ensureSentenceEnd(localizedCorrect)}',
        );
      }

      final rawExp = (explanationPl ?? '').trim();
      if (rawExp.isNotEmpty) {
        final resolvedExp = language == AppLanguage.pl
            ? rawExp
            : await ExplanationTranslatorService.translate(
                rawExp,
                language.code,
                httpClient: httpClient,
              );
        if (resolvedExp.trim().isNotEmpty) {
          buffer.write(' ');
          buffer.write(
            '${T.t('Wyjaśnienie:', language: language)} '
            '${_ensureSentenceEnd(resolvedExp.trim())}',
          );
        }
      }
    }

    return buffer.toString().trim();
  }

  static String _ensureSentenceEnd(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return '';
    final last = trimmed[trimmed.length - 1];
    if (last == '.' || last == '!' || last == '?' || last == ':') {
      return trimmed;
    }
    return '$trimmed.';
  }

  /// Rozpoczyna lub zatrzymuje odczyt bieżącego [QuestionModel].
  Future<bool> toggleSpeakModel({
    required QuestionModel question,
    required AppLanguage language,
    bool includeExplanation = false,
  }) {
    final key = '${question.id}_${includeExplanation ? 'exp' : 'q'}';
    if (_isSpeaking.value) {
      return stop().then((_) => false);
    }
    return speakRaw(
      utteranceKey: key,
      questionText: question.getQuestion(language.code),
      isYesNo: question.isYesNo,
      answers: question.getAnswers(language.code),
      language: language,
      includeExplanation: includeExplanation,
      correctAnswer: question.correctAnswer,
      explanationPl: question.explanationPl,
    );
  }

  /// Rozpoczyna lub zatrzymuje odczyt na podstawie surowych pól pytania.
  Future<bool> toggleSpeakRaw({
    required String utteranceKey,
    required String questionText,
    required bool isYesNo,
    required List<String> answers,
    required AppLanguage language,
    bool includeExplanation = false,
    String? correctAnswer,
    String? explanationPl,
  }) {
    if (_isSpeaking.value) {
      return stop().then((_) => false);
    }
    return speakRaw(
      utteranceKey: utteranceKey,
      questionText: questionText,
      isYesNo: isYesNo,
      answers: answers,
      language: language,
      includeExplanation: includeExplanation,
      correctAnswer: correctAnswer,
      explanationPl: explanationPl,
    );
  }

  /// Odczytuje przekazane pytanie i odpowiedzi (opcjonalnie z wyjaśnieniem).
  Future<bool> speakRaw({
    required String utteranceKey,
    required String questionText,
    required bool isYesNo,
    required List<String> answers,
    required AppLanguage language,
    bool includeExplanation = false,
    String? correctAnswer,
    String? explanationPl,
    http.Client? httpClient,
  }) async {
    final int token = ++_generation;
    await _backend.stop();
    if (token != _generation) return false;

    final script = await buildQuestionSpeechText(
      questionText: questionText,
      isYesNo: isYesNo,
      answers: answers,
      language: language,
      includeExplanation: includeExplanation,
      correctAnswer: correctAnswer,
      explanationPl: explanationPl,
      httpClient: httpClient,
    );
    if (token != _generation || script.isEmpty) {
      _isSpeaking.value = false;
      _activeKey.value = null;
      return false;
    }

    _activeKey.value = utteranceKey;
    _isSpeaking.value = true;

    final started = await _backend.speak(
      script,
      localeTag: localeTagFor(language),
      onCompleted: () {
        if (token == _generation) {
          _isSpeaking.value = false;
          _activeKey.value = null;
        }
      },
      onCancelled: () {
        if (token == _generation) {
          _isSpeaking.value = false;
          _activeKey.value = null;
        }
      },
      onError: () {
        if (token == _generation) {
          _isSpeaking.value = false;
          _activeKey.value = null;
        }
      },
    );

    if (!started && token == _generation) {
      _isSpeaking.value = false;
      _activeKey.value = null;
    }
    return started;
  }

  /// Odczytuje dowolny tekst wykładowy/merytoryczny w podanym języku.
  Future<bool> speakText({
    required String utteranceKey,
    required String text,
    AppLanguage language = AppLanguage.pl,
  }) async {
    final int token = ++_generation;
    await _backend.stop();
    if (token != _generation) return false;

    final String trimmed = text.trim();
    if (trimmed.isEmpty) {
      _isSpeaking.value = false;
      _activeKey.value = null;
      return false;
    }

    _activeKey.value = utteranceKey;
    _isSpeaking.value = true;

    final bool started = await _backend.speak(
      trimmed,
      localeTag: localeTagFor(language),
      onCompleted: () {
        if (token == _generation) {
          _isSpeaking.value = false;
          _activeKey.value = null;
        }
      },
      onCancelled: () {
        if (token == _generation) {
          _isSpeaking.value = false;
          _activeKey.value = null;
        }
      },
      onError: () {
        if (token == _generation) {
          _isSpeaking.value = false;
          _activeKey.value = null;
        }
      },
    );

    if (!started && token == _generation) {
      _isSpeaking.value = false;
      _activeKey.value = null;
    }
    return started;
  }

  /// Rozpoczyna lub zatrzymuje odczyt dowolnego tekstu (np. slajdu wykładu OSK).
  Future<bool> toggleSpeakText({
    required String utteranceKey,
    required String text,
    AppLanguage language = AppLanguage.pl,
  }) {
    if (_isSpeaking.value && _activeKey.value == utteranceKey) {
      return stop().then((_) => false);
    }
    return speakText(
      utteranceKey: utteranceKey,
      text: text,
      language: language,
    );
  }

  /// Natychmiast przerywa aktywny odczyt.
  Future<void> stop() async {
    final bool hadActiveSpeech = _isSpeaking.value || _activeKey.value != null;
    _generation++;
    _isSpeaking.value = false;
    _activeKey.value = null;
    if (hadActiveSpeech) {
      await _backend.stop();
    }
  }
}
