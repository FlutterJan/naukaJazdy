import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:nauka_jazdy/core/localization/multilingual_question_explanation_service.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/explanation_translator_service.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/models/ai_instructor_models.dart';
import 'package:nauka_jazdy/features/ai_instructor/services/offline_word_knowledge.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Provider udostępniający aktywną implementację [AiInstructorService].
///
/// Jeśli aplikacja została uruchomiona z `--dart-define=GEMINI_API_KEY=...`
/// (lub niestandardowym endpointem `--dart-define=GEMINI_API_ENDPOINT=...`),
/// domyślnie używa konektora Gemini z płynnym fallbackiem do silnika offline WORD.
final aiInstructorServiceProvider = Provider<AiInstructorService>((ref) {
  final RoadSignRepository signRepo = ref.watch(roadSignRepositoryProvider);
  final offline = OfflineRuleBasedAiInstructorService(signRepository: signRepo);
  if (GeminiAiInstructorService.hasConfiguredCredentials) {
    return GeminiAiInstructorService(fallbackService: offline);
  }
  return offline;
});

/// Wyjątek zgłaszany przy błędzie komunikacji z zewnętrznym modelem AI bez ustawionego fallbacku.
class AiInstructorException implements Exception {
  final String message;
  final int? statusCode;

  const AiInstructorException(this.message, {this.statusCode});

  @override
  String toString() => statusCode == null
      ? 'AiInstructorException: $message'
      : 'AiInstructorException($statusCode): $message';
}

/// Kontrakt serwisu Wirtualnego AI Instruktora WORD.
abstract interface class AiInstructorService {
  String get engineName;

  Future<AiInstructorReply> ask({
    required AiQuestionContext context,
    required String userMessage,
    AiQuickPrompt? quickPrompt,
    List<AiChatMessage> history = const <AiChatMessage>[],
  });
}

enum _OfflineIntent {
  simpleExplanation,
  trafficCodeArticle,
  examTrapsAdvice,
  generalFollowUp,
}

/// Rozbudowany, deterministyczny silnik regułowo-kontekstowy działający w 100% offline.
///
/// Analizuje kodowane i opisowe znaki drogowe (z [RoadSignRepository]), słowa kluczowe,
/// kategorię tematyczną z CSV, oficjalne wyjaśnienie egzaminacyjne, podwójne przeczenia
/// oraz wagę punktową pytania WORD.
class OfflineRuleBasedAiInstructorService implements AiInstructorService {
  final RoadSignRepository? _signRepository;

  const OfflineRuleBasedAiInstructorService({
    RoadSignRepository? signRepository,
  }) : _signRepository = signRepository;

  @override
  String get engineName => 'Offline WORD Rule Engine';

  @override
  Future<AiInstructorReply> ask({
    required AiQuestionContext context,
    required String userMessage,
    AiQuickPrompt? quickPrompt,
    List<AiChatMessage> history = const <AiChatMessage>[],
  }) async {
    final OfflineQuestionAnalysis analysis = OfflineWordKnowledge.analyze(
      context,
      userMessage: userMessage,
      signRepository: _signRepository,
    );
    final _OfflineIntent intent = _classifyIntent(userMessage, quickPrompt);
    final AppLanguage lang = context.appLanguage;

    final String responseText = switch (intent) {
      _OfflineIntent.simpleExplanation =>
        _buildSimpleExplanation(context, analysis, lang),
      _OfflineIntent.trafficCodeArticle =>
        _buildTrafficCodeResponse(context, analysis, lang),
      _OfflineIntent.examTrapsAdvice =>
        _buildExamTrapsResponse(context, analysis, lang),
      _OfflineIntent.generalFollowUp =>
        _buildFollowUpResponse(context, analysis, userMessage, lang),
    };

    return AiInstructorReply(
      text: responseText,
      source: AiResponseSource.offlineRuleEngine,
      citedLaw: analysis.resolvedLawCitation,
      detectedSignCodes: analysis.detectedSignCodes,
      createdAt: DateTime.now(),
    );
  }

  _OfflineIntent _classifyIntent(
    String userMessage,
    AiQuickPrompt? quickPrompt,
  ) {
    if (quickPrompt == AiQuickPrompt.simpleExplanation) {
      return _OfflineIntent.simpleExplanation;
    }
    if (quickPrompt == AiQuickPrompt.trafficCodeArticle) {
      return _OfflineIntent.trafficCodeArticle;
    }
    if (quickPrompt == AiQuickPrompt.examTrapsAdvice) {
      return _OfflineIntent.examTrapsAdvice;
    }

    final String lower = userMessage.trim().toLowerCase();
    if (lower.contains('mandat') ||
        lower.contains('punkty karne') ||
        lower.contains('taryfikator') ||
        lower.contains('kara') ||
        lower.contains('fine') ||
        lower.contains('strafe') ||
        lower.contains('штраф')) {
      return _OfflineIntent.generalFollowUp;
    }
    if (lower.contains('artykuł') ||
        lower.contains('kodeks') ||
        lower.contains('ustaw') ||
        lower.contains('przepis') ||
        lower.contains('praw') ||
        lower.contains('article') ||
        lower.contains('statut') ||
        lower.contains('paragraf') ||
        lower.contains('статт')) {
      return _OfflineIntent.trafficCodeArticle;
    }
    if (lower.contains('uważać') ||
        lower.contains('pułap') ||
        lower.contains('haczyk') ||
        lower.contains('podchwyt') ||
        lower.contains('podobn') ||
        lower.contains('błąd') ||
        lower.contains('trap') ||
        lower.contains('mistake') ||
        lower.contains('falle') ||
        lower.contains('пастк')) {
      return _OfflineIntent.examTrapsAdvice;
    }
    if (lower.contains('prost') ||
        lower.contains('nie rozumiem') ||
        lower.contains('wytłumacz') ||
        lower.contains('dlaczego') ||
        lower.contains('o co chodzi') ||
        lower.contains('explain') ||
        lower.contains('simple') ||
        lower.contains('einfach') ||
        lower.contains('простим')) {
      return _OfflineIntent.simpleExplanation;
    }
    return _OfflineIntent.generalFollowUp;
  }

  String _buildSimpleExplanation(
    AiQuestionContext ctx,
    OfflineQuestionAnalysis analysis,
    AppLanguage lang,
  ) {
    final StringBuffer out = StringBuffer();
    final String verdict = T.pick(
      pl: '**Poprawna odpowiedź: ${ctx.correctAnswerDisplay}**',
      en: '**Correct answer: ${ctx.correctAnswerDisplay}**',
      de: '**Richtige Antwort: ${ctx.correctAnswerDisplay}**',
      uk: '**Правильна відповідь: ${ctx.correctAnswerDisplay}**',
      language: lang,
    );
    out.writeln(verdict);

    if (ctx.didUserAnswerCorrectly == false && ctx.userAnswerDisplay != null) {
      out.writeln();
      out.writeln(
        T.pick(
          pl: 'Wybrałeś odpowiedź **${ctx.userAnswerDisplay}** — zobaczmy krok po kroku, skąd wynika prawidłowa decyzja.',
          en: 'You selected **${ctx.userAnswerDisplay}** — here is the simple rule behind the right choice.',
          de: 'Du hast **${ctx.userAnswerDisplay}** gewählt — schauen wir uns die einfache Regel an.',
          uk: 'Ти обрав **${ctx.userAnswerDisplay}** — розберімо просту логіку правильної відповіді.',
          language: lang,
        ),
      );
    }

    final String? localizedOfficial = _resolveOfficialExplanation(ctx, lang);
    if (localizedOfficial != null) {
      out.writeln();
      out.writeln(
        T.pick(
          pl: '**Co mówi oficjalna baza WORD:** $localizedOfficial',
          en: '**Official WORD note:** $localizedOfficial',
          de: '**Offizielle WORD-Notiz:** $localizedOfficial',
          uk: '**Офіційне пояснення WORD:** $localizedOfficial',
          language: lang,
        ),
      );
    }

    if (analysis.primaryTopic != null) {
      out.writeln();
      out.writeln(
        T.pick(
          pl: '**Po ludzku (zasada z kursu):** ${_pickRuleText(analysis.primaryTopic!.simpleExplanation, lang)}',
          en: '**In plain words:** ${_pickRuleText(analysis.primaryTopic!.simpleExplanation, lang)}',
          de: '**Einfach erklärt:** ${_pickRuleText(analysis.primaryTopic!.simpleExplanation, lang)}',
          uk: '**Простими словами:** ${_pickRuleText(analysis.primaryTopic!.simpleExplanation, lang)}',
          language: lang,
        ),
      );
    } else if (ctx.thematicCategory.isNotEmpty) {
      out.writeln();
      out.writeln(
        T.pick(
          pl: '**Dział (${ctx.thematicCategory}):** Skup się na bezpieczeństwie i regule pierwszeństwa wskazanej w pytaniu za ${ctx.points} pkt.',
          en: '**Topic (${T.t(ctx.thematicCategory, language: lang)}):** Focus on the core safety priority described in this ${ctx.points}-point question.',
          de: '**Bereich (${T.t(ctx.thematicCategory, language: lang)}):** Achte auf die Sicherheitsregel dieser ${ctx.points}-Punkte-Frage.',
          uk: '**Розділ (${T.t(ctx.thematicCategory, language: lang)}):** Зверни увагу на ключове правило безпеки у цьому питанні на ${ctx.points} бали.',
          language: lang,
        ),
      );
    }

    _appendSignInsights(out, analysis, lang, maxCount: 2);
    return out.toString().trim();
  }

  String _buildTrafficCodeResponse(
    AiQuestionContext ctx,
    OfflineQuestionAnalysis analysis,
    AppLanguage lang,
  ) {
    final StringBuffer out = StringBuffer();
    out.writeln(
      T.pick(
        pl: '**Podstawa prawna:** ${analysis.resolvedLawCitation}',
        en: '**Legal basis (Polish Traffic Law):** ${analysis.resolvedLawCitation}',
        de: '**Rechtsgrundlage (Polnisches StVO/PRD):** ${analysis.resolvedLawCitation}',
        uk: '**Правова основа (ПДР Польщі / PRD):** ${analysis.resolvedLawCitation}',
        language: lang,
      ),
    );

    if (analysis.primaryTopic != null) {
      out.writeln();
      out.writeln(
        _pickRuleText(analysis.primaryTopic!.legalDetails, lang),
      );
    }

    if (analysis.secondaryTopic != null) {
      out.writeln();
      out.writeln(
        T.pick(
          pl: '**Powiązany przepis (${analysis.secondaryTopic!.citedLaw}):** ${_pickRuleText(analysis.secondaryTopic!.simpleExplanation, lang)}',
          en: '**Related rule (${analysis.secondaryTopic!.citedLaw}):** ${_pickRuleText(analysis.secondaryTopic!.simpleExplanation, lang)}',
          de: '**Zusätzliche Vorschrift (${analysis.secondaryTopic!.citedLaw}):** ${_pickRuleText(analysis.secondaryTopic!.simpleExplanation, lang)}',
          uk: '**Пов’язана норма (${analysis.secondaryTopic!.citedLaw}):** ${_pickRuleText(analysis.secondaryTopic!.simpleExplanation, lang)}',
          language: lang,
        ),
      );
    }

    _appendSignInsights(out, analysis, lang, maxCount: 3);

    out.writeln();
    out.writeln(
      T.pick(
        pl: '**Waga egzaminacyjna:** ${ctx.points} pkt w dziale „${ctx.thematicCategory}”. Poprawny wybór: **${ctx.correctAnswerDisplay}**.',
        en: '**Exam weight:** ${ctx.points} pts in „${T.t(ctx.thematicCategory, language: lang)}”. Correct option: **${ctx.correctAnswerDisplay}**.',
        de: '**Prüfungsgewicht:** ${ctx.points} Pkt im Bereich „${T.t(ctx.thematicCategory, language: lang)}”. Richtig: **${ctx.correctAnswerDisplay}**.',
        uk: '**Вага на іспиті:** ${ctx.points} б. у розділі „${T.t(ctx.thematicCategory, language: lang)}”. Правильно: **${ctx.correctAnswerDisplay}**.',
        language: lang,
      ),
    );
    return out.toString().trim();
  }

  String _buildExamTrapsResponse(
    AiQuestionContext ctx,
    OfflineQuestionAnalysis analysis,
    AppLanguage lang,
  ) {
    final StringBuffer out = StringBuffer();
    out.writeln(
      T.pick(
        pl: '**Na co uważać na egzaminie WORD (pytanie za ${ctx.points} pkt):**',
        en: '**What to watch out for on the WORD exam (${ctx.points}-pt question):**',
        de: '**Worauf du bei der WORD-Prüfung achten musst (${ctx.points}-Pkt-Frage):**',
        uk: '**На що звернути увагу на іспиті WORD (питання на ${ctx.points} б.):**',
        language: lang,
      ),
    );

    if (analysis.hasWeightWarning3Pts) {
      out.writeln();
      out.writeln(
        T.pick(
          pl: '• **Krytyczna waga 3 pkt:** Błąd tutaj pochłania aż połowę dopuszczalnego limitu na egzaminie (68/74 pkt, czyli max 6 straconych punktów!).',
          en: '• **Critical 3-point weight:** Missing one 3-pt question uses up half of your entire mistake budget (68/74 pts minimum to pass)!',
          de: '• **Kritisches 3-Punkte-Gewicht:** Ein Fehler verbraucht die Hälfte deines gesamten Fehlerbudgets (68/74 Pkt nötig)!',
          uk: '• **Критична вага 3 бали:** Помилка тут забирає половину всього допустимого ліміту помилок (поріг 68/74 б.)!',
          language: lang,
        ),
      );
    }

    if (analysis.hasDoubleNegationTrap) {
      out.writeln();
      out.writeln(
        T.pick(
          pl: '• **Pułapka podwójnego przeczenia („zabrania się / nie wolno / mimo”):** Sprawdź, czy odpowiedź „${ctx.correctAnswerDisplay}” potwierdza zakaz zawarty w treści, a nie samą możliwość jazdy.',
          en: '• **Negative-wording trap („prohibited / not allowed / despite”):** Make sure „${ctx.correctAnswerDisplay}” answers the exact prohibition asked, not the opposite instinct.',
          de: '• **Verneinungsfalle („verboten / nicht erlaubt / trotz”):** Prüfe genau, ob „${ctx.correctAnswerDisplay}” das Verbot selbst bestätigt oder verneint.',
          uk: '• **Пастка заперечення („забороняється / не дозволяється / попри”):** Перевір, чи «${ctx.correctAnswerDisplay}» відповідає саме на сформульовану заборону.',
          language: lang,
        ),
      );
    }

    if (analysis.highlightedNumbers.isNotEmpty) {
      final joined = analysis.highlightedNumbers.take(4).join(', ');
      out.writeln();
      out.writeln(
        T.pick(
          pl: '• **Kluczowe liczby do zapamiętania:** **$joined** — komisja WORD często zmienia jedną cyfrę w podobnych wariantach.',
          en: '• **Exam numbers to lock in:** **$joined** — WORD variants often tweak one number here.',
          de: '• **Prüfungsrelevante Zahlen:** **$joined** — WORD ändert oft genau diese Werte.',
          uk: '• **Ключові цифри для іспиту:** **$joined** — у подібних білетах WORD часто змінює саме одне число.',
          language: lang,
        ),
      );
    }

    if (analysis.primaryTopic != null) {
      out.writeln();
      out.writeln(_pickRuleText(analysis.primaryTopic!.examTraps, lang));
    }

    _appendSignInsights(out, analysis, lang, maxCount: 2);
    return out.toString().trim();
  }

  String _buildFollowUpResponse(
    AiQuestionContext ctx,
    OfflineQuestionAnalysis analysis,
    String userMessage,
    AppLanguage lang,
  ) {
    final String lower = userMessage.toLowerCase();
    final StringBuffer out = StringBuffer();

    // Specjalna obsługa pytań o mandat / taryfikator
    if (lower.contains('mandat') ||
        lower.contains('punkty karne') ||
        lower.contains('kara') ||
        lower.contains('fine') ||
        lower.contains('strafe') ||
        lower.contains('штраф')) {
      out.writeln(
        T.pick(
          pl: '**Konsekwencje i taryfikator 2026:** Oprócz utraty **${ctx.points} pkt** na egzaminie WORD, naruszenia tej reguły (${analysis.resolvedLawCitation}) wiążą się w Polsce z wysokimi mandatami (np. od 300–500 zł za parkowanie na zakazie, przez 1500 zł / 15 pkt karnych przy nieustąpieniu pieszemu lub wyprzedzaniu na przejściu, aż po recydywę 2× mandat).',
          en: '**Real-world consequences (2026 Tariff):** Beyond losing **${ctx.points} exam points**, violating ${analysis.resolvedLawCitation} in Poland carries steep fines (e.g., 300–500 PLN for illegal parking up to 1500 PLN & 15 penalty points for pedestrian/crosswalk offenses, doubled on repeat offense).',
          de: '**Folgen & Bußgeldkatalog 2026:** Neben dem Verlust von **${ctx.points} Pkt** in der Prüfung drohen in Polen hohe Bußgelder (z. B. 1500 PLN & 15 Punkte bei Verstößen am Zebrastreifen).',
          uk: '**Наслідки та штрафи 2026:** Окрім втрати **${ctx.points} б.** на іспиті WORD, порушення ${analysis.resolvedLawCitation} у Польщі тягне серйозні штрафи (наприклад, 1500 PLN та 15 штрафних балів за порушення біля переходу).',
          language: lang,
        ),
      );
      out.writeln();
    }

    // Sprawdzenie, czy kursant zapytał o konkretny wariant odpowiedzi (np. "Dlaczego nie B?")
    final String? mentionedOption = _extractMentionedOption(lower, ctx);
    if (mentionedOption != null) {
      out.writeln(
        T.pick(
          pl: '**Porównanie z opcją $mentionedOption:** Prawidłowa jest wyłącznie odpowiedź **${ctx.correctAnswerDisplay}**, ponieważ najpełniej spełnia wymóg z ${analysis.resolvedLawCitation}.',
          en: '**Comparing with option $mentionedOption:** Only **${ctx.correctAnswerDisplay}** strictly satisfies ${analysis.resolvedLawCitation}.',
          de: '**Vergleich mit Option $mentionedOption:** Nur **${ctx.correctAnswerDisplay}** erfüllt ${analysis.resolvedLawCitation} vollständig.',
          uk: '**Порівняння з варіантом $mentionedOption:** Лише відповідь **${ctx.correctAnswerDisplay}** повністю відповідає нормі ${analysis.resolvedLawCitation}.',
          language: lang,
        ),
      );
      out.writeln();
    }

    // Główne kompendium dopasowane do pytania kursanta
    out.writeln(
      _buildSimpleExplanation(ctx, analysis, lang),
    );
    out.writeln();
    out.writeln(
      T.pick(
        pl: '**Podstawa prawna:** ${analysis.resolvedLawCitation}',
        en: '**Legal reference:** ${analysis.resolvedLawCitation}',
        de: '**Rechtsgrundlage:** ${analysis.resolvedLawCitation}',
        uk: '**Правова підстава:** ${analysis.resolvedLawCitation}',
        language: lang,
      ),
    );

    return out.toString().trim();
  }

  String? _extractMentionedOption(String lowerMsg, AiQuestionContext ctx) {
    final String correctNorm =
        AiQuestionContext.normalizeChoiceToken(ctx.correctAnswer) ?? '';
    for (final token in const <String>['a', 'b', 'c']) {
      final hasOption = RegExp(r'(?:odp|opcj|wariant|option|wyb|nie)\s+' + token + r'\b')
              .hasMatch(lowerMsg) ||
          RegExp(r'\b' + token + r'\b').hasMatch(lowerMsg);
      if (hasOption && token.toUpperCase() != correctNorm) {
        return token.toUpperCase();
      }
    }
    return null;
  }

  String? _resolveOfficialExplanation(AiQuestionContext ctx, AppLanguage lang) {
    final raw = ctx.explanationPl.trim();
    if (raw.isEmpty) return null;
    if (lang == AppLanguage.pl) {
      return MultilingualQuestionExplanationService.instance
          .localizedExplanationFromText(
        explanationPl: raw,
        language: AppLanguage.pl,
        questionTextPl: ctx.questionTextPl ?? ctx.questionText,
        correctAnswer: ctx.correctAnswer,
        thematicCategory: ctx.thematicCategory,
        questionId: ctx.questionId,
      );
    }
    final cached = ExplanationTranslatorService.getCached(raw, lang.code);
    if (cached != null && cached.trim().isNotEmpty && cached.trim() != raw) {
      return cached.trim();
    }
    return MultilingualQuestionExplanationService.instance
        .localizedExplanationFromText(
      explanationPl: raw,
      language: lang,
      questionTextPl: ctx.questionTextPl ?? ctx.questionText,
      correctAnswer: ctx.correctAnswer,
      thematicCategory: ctx.thematicCategory,
      questionId: ctx.questionId,
    );
  }

  void _appendSignInsights(
    StringBuffer out,
    OfflineQuestionAnalysis analysis,
    AppLanguage lang, {
    required int maxCount,
  }) {
    if (analysis.detectedSignCodes.isEmpty) return;

    final Map<String, RoadSignModel> byCode = <String, RoadSignModel>{
      for (final sign in analysis.resolvedSigns) sign.code.toUpperCase(): sign,
    };

    final List<String> lines = <String>[];
    for (final code in analysis.detectedSignCodes) {
      if (lines.length >= maxCount) break;
      final model = byCode[code.toUpperCase()];
      final desc = OfflineWordKnowledge.describeSign(
        code,
        model: model,
        language: lang,
      );
      if (desc != null && desc.isNotEmpty) {
        lines.add('• $desc');
      }
    }

    if (lines.isEmpty) return;
    out.writeln();
    out.writeln(
      T.pick(
        pl: '**Znaki powiązane z tym pytaniem:**',
        en: '**Road signs detected in this question:**',
        de: '**Erkannte Verkehrszeichen zu dieser Frage:**',
        uk: '**Дорожні знаки, виявлені у цьому питанні:**',
        language: lang,
      ),
    );
    for (final line in lines) {
      out.writeln(line);
    }
  }

  String _pickRuleText(
    ({String pl, String en, String de, String uk}) texts,
    AppLanguage lang,
  ) {
    return T.pick(
      pl: texts.pl,
      en: texts.en,
      de: texts.de,
      uk: texts.uk,
      language: lang,
    );
  }
}

/// Opcjonalny konektor Google Gemini API konfigurowany przez:
/// `--dart-define=GEMINI_API_KEY=...` (oraz opcjonalnie `--dart-define=GEMINI_API_ENDPOINT=...`).
///
/// Gdy podany jest [fallbackService], błędy sieciowe, timeout lub brak klucza
/// płynnie przełączają odpowiedź na lokalny silnik offline WORD bez blokowania kursanta.
class GeminiAiInstructorService implements AiInstructorService {
  static const String envApiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String envEndpointUrl = String.fromEnvironment(
    'GEMINI_API_ENDPOINT',
    defaultValue:
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent',
  );
  static const String defaultEndpointUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

  static bool get hasConfiguredApiKey => envApiKey.trim().isNotEmpty;
  static bool get hasConfiguredCredentials =>
      hasConfiguredApiKey || envEndpointUrl.trim() != defaultEndpointUrl;

  final String _apiKey;
  final Uri _endpointUri;
  final http.Client? _httpClient;
  final AiInstructorService? fallbackService;
  final Duration timeout;

  GeminiAiInstructorService({
    String? apiKey,
    String? endpointUrl,
    http.Client? httpClient,
    this.fallbackService,
    this.timeout = const Duration(seconds: 15),
  })  : _apiKey = (apiKey ?? envApiKey).trim(),
        _endpointUri = Uri.parse(
          (endpointUrl ?? envEndpointUrl).trim().isNotEmpty
              ? (endpointUrl ?? envEndpointUrl).trim()
              : defaultEndpointUrl,
        ),
        _httpClient = httpClient;

  @override
  String get engineName => 'Gemini AI';

  bool get _isCustomProxyEndpoint =>
      _endpointUri.host != 'generativelanguage.googleapis.com';

  @override
  Future<AiInstructorReply> ask({
    required AiQuestionContext context,
    required String userMessage,
    AiQuickPrompt? quickPrompt,
    List<AiChatMessage> history = const <AiChatMessage>[],
  }) async {
    if (_apiKey.isEmpty && !_isCustomProxyEndpoint) {
      if (fallbackService != null) {
        return fallbackService!.ask(
          context: context,
          userMessage: userMessage,
          quickPrompt: quickPrompt,
          history: history,
        );
      }
      throw const AiInstructorException(
        'Brak klucza GEMINI_API_KEY (--dart-define=GEMINI_API_KEY=...).',
      );
    }

    final bool ownsClient = _httpClient == null;
    final http.Client client = _httpClient ?? http.Client();
    try {
      final Map<String, String> headers = <String, String>{
        'Content-Type': 'application/json',
        if (_apiKey.isNotEmpty) 'x-goog-api-key': _apiKey,
      };
      final Map<String, dynamic> payload = buildRequestPayload(
        context: context,
        userMessage: userMessage,
        quickPrompt: quickPrompt,
        history: history,
      );

      final http.Response response = await client
          .post(
            _endpointUri,
            headers: headers,
            body: jsonEncode(payload),
          )
          .timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AiInstructorException(
          'Gemini HTTP error ${response.statusCode}',
          statusCode: response.statusCode,
        );
      }

      final String replyText = extractTextFromResponse(response.body);
      final List<String> detectedSigns = OfflineWordKnowledge.extractSignCodes(
        '${context.questionTextPl ?? context.questionText} ${context.explanationPl} $replyText',
        includeSemantic: false,
      );
      final String? citedLaw = OfflineWordKnowledge.extractLawCitation(replyText);

      return AiInstructorReply(
        text: replyText,
        source: AiResponseSource.geminiOnline,
        citedLaw: citedLaw,
        detectedSignCodes: detectedSigns,
        createdAt: DateTime.now(),
      );
    } catch (error) {
      if (fallbackService != null) {
        return fallbackService!.ask(
          context: context,
          userMessage: userMessage,
          quickPrompt: quickPrompt,
          history: history,
        );
      }
      if (error is AiInstructorException) rethrow;
      throw AiInstructorException(error.toString());
    } finally {
      if (ownsClient) {
        client.close();
      }
    }
  }

  /// Buduje uporządkowany payload JSON dla Gemini API z pełnym kontekstem pytania WORD.
  @visibleForTesting
  static Map<String, dynamic> buildRequestPayload({
    required AiQuestionContext context,
    required String userMessage,
    AiQuickPrompt? quickPrompt,
    List<AiChatMessage> history = const <AiChatMessage>[],
  }) {
    final String targetLanguageName = switch (context.appLanguage) {
      AppLanguage.en => 'English',
      AppLanguage.de => 'German',
      AppLanguage.uk => 'Ukrainian',
      AppLanguage.pl => 'Polish',
    };

    final StringBuffer contextPrompt = StringBuffer()
      ..writeln('KONTEKST PYTANIA EGZAMINACYJNEGO WORD:')
      ..writeln('- ID pytania: ${context.questionId ?? "brak"}')
      ..writeln('- Kategoria prawa jazdy: ${context.licenseCode ?? "B"}')
      ..writeln('- Waga punktowa: ${context.points} pkt')
      ..writeln('- Dział tematyczny: ${context.thematicCategory}')
      ..writeln('- Treść pytania: ${context.questionText}')
      ..writeln('- Warianty odpowiedzi:')
      ..writeln(
        context.labeledOptions
            .map((opt) => '  * ${opt.label}: ${opt.text}')
            .join('\n'),
      )
      ..writeln('- Poprawna odpowiedź: ${context.correctAnswerDisplay}')
      ..writeln(
        '- Odpowiedź kursanta: ${context.userAnswerDisplay ?? "jeszcze nie wybrano"}',
      )
      ..writeln(
        '- Oficjalne wyjaśnienie z bazy CSV: ${context.explanationPl.isNotEmpty ? context.explanationPl : "brak dodatkowego opisu"}',
      );

    final String focusInstruction = switch (quickPrompt) {
      AiQuickPrompt.simpleExplanation =>
        'Skup się na bardzo prostym, życiowym wytłumaczeniu, dlaczego ta odpowiedź jest poprawna.',
      AiQuickPrompt.trafficCodeArticle =>
        'Wskaż konkretne artykuły Ustawy Prawo o ruchu drogowym (PRD) lub paragrafy Rozporządzenia w sprawie znaków i sygnałów drogowych oraz krótko je omów.',
      AiQuickPrompt.examTrapsAdvice =>
        'Wskaż typowe pułapki egzaminacyjne WORD, mylone znaki i na co uważać w podobnych pytaniach.',
      null => 'Odpowiedz precyzyjnie na pytanie kursanta w oparciu o powyższy kontekst.',
    };

    final List<AiChatMessage> recentHistory = history.length > 8
        ? history.sublist(history.length - 8)
        : history;

    final List<Map<String, dynamic>> contents = <Map<String, dynamic>>[
      for (final msg in recentHistory)
        <String, dynamic>{
          'role': msg.isUser ? 'user' : 'model',
          'parts': <Map<String, String>>[
            <String, String>{'text': msg.text},
          ],
        },
      <String, dynamic>{
        'role': 'user',
        'parts': <Map<String, String>>[
          <String, String>{
            'text': '$focusInstruction\n\nPytanie kursanta: $userMessage',
          },
        ],
      },
    ];

    return <String, dynamic>{
      'system_instruction': <String, dynamic>{
        'parts': <Map<String, String>>[
          <String, String>{
            'text':
                'Jesteś Wirtualnym AI Instruktorem WORD pomagającym zdać polski egzamin na prawo jazdy. '
                    'Odpowiadaj zwięźle, konkretnie i bez lania wody w języku: $targetLanguageName. '
                    'Opieraj się wyłącznie na polskim Prawie o ruchu drogowym i Rozporządzeniu ws. znaków i sygnałów drogowych. '
                    'Możesz wyróżniać kluczowe zasady pogrubieniem **tekst**.\n\n'
                    '$contextPrompt',
          },
        ],
      },
      'contents': contents,
      'generationConfig': <String, dynamic>{
        'temperature': 0.35,
        'maxOutputTokens': 700,
      },
    };
  }

  /// Parsuje tekst odpowiedzi z formatu JSON zwracanego przez Gemini `generateContent`.
  @visibleForTesting
  static String extractTextFromResponse(String rawJson) {
    final dynamic decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const AiInstructorException('Nieprawidłowa odpowiedź JSON z Gemini API.');
    }
    final dynamic candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      throw const AiInstructorException('Brak kandydatów w odpowiedzi Gemini API.');
    }
    final dynamic first = candidates.first;
    if (first is! Map<String, dynamic>) {
      throw const AiInstructorException('Nieprawidłowy format kandydata Gemini.');
    }
    final dynamic content = first['content'];
    if (content is! Map<String, dynamic>) {
      throw const AiInstructorException('Brak pola content w odpowiedzi Gemini.');
    }
    final dynamic parts = content['parts'];
    if (parts is! List || parts.isEmpty) {
      throw const AiInstructorException('Brak części tekstu w odpowiedzi Gemini.');
    }

    final String joined = parts
        .whereType<Map<String, dynamic>>()
        .map((p) => (p['text'] as String?) ?? '')
        .where((t) => t.trim().isNotEmpty)
        .join('\n')
        .trim();

    if (joined.isEmpty) {
      throw const AiInstructorException('Pusta odpowiedź tekstowa z Gemini API.');
    }
    return joined;
  }
}
