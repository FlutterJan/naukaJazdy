import 'dart:async';
import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:nauka_jazdy/core/localization/multilingual_question_explanation_service.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/explanation_translator_service.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/models/ai_instructor_models.dart';
import 'package:nauka_jazdy/features/ai_instructor/services/offline_word_knowledge.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Provider udostępniający aktywną implementację [AiInstructorService].
///
/// Gdy Firebase jest zainicjalizowany ([FirebaseBootstrap.isAvailable]), używa
/// serwerowego proxy [CloudProxyAiInstructorService] (`askAiInstructor`)
/// z automatycznym fallbackiem do [OfflineRuleBasedAiInstructorService].
final aiInstructorServiceProvider = Provider<AiInstructorService>((ref) {
  final RoadSignRepository signRepo = ref.watch(roadSignRepositoryProvider);
  final offline = OfflineRuleBasedAiInstructorService(signRepository: signRepo);
  if (FirebaseBootstrap.isAvailable) {
    return CloudProxyAiInstructorService(fallbackService: offline);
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

    final String responseText = _buildStructuredExpertResponse(
      context,
      analysis,
      intent: intent,
      userMessage: userMessage,
      lang: lang,
    );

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

  /// Strukturalna Odpowiedź Ekspercka 4-Krokowa zgodna ze stanem prawnym PoRD 2026:
  /// 1. 🎯 Werdykt i Haczyk w 1 zdaniu
  /// 2. 🛑 Znaki i Sygnały w tej sytuacji (QuestionSignLinkerService)
  /// 3. ⚖️ Przepis Prawa o ruchu drogowym (LegalArticleCitationResolver)
  /// 4. 🚗 Wskazówka Praktyczna do Auta (od Instruktora OSK)
  String _buildStructuredExpertResponse(
    AiQuestionContext ctx,
    OfflineQuestionAnalysis analysis, {
    required _OfflineIntent intent,
    required String userMessage,
    required AppLanguage lang,
  }) {
    final StringBuffer out = StringBuffer();

    _appendStep1VerdictAndTrap(
      out,
      ctx,
      analysis,
      intent: intent,
      userMessage: userMessage,
      lang: lang,
    );
    out.writeln();
    _appendStep2SignsAndSignals(out, analysis, lang);
    out.writeln();
    _appendStep3LegalRule(out, ctx, analysis, intent: intent, lang: lang);
    out.writeln();
    _appendStep4PracticalCarTip(out, ctx, analysis, lang);

    return out.toString().trim();
  }

  void _appendStep1VerdictAndTrap(
    StringBuffer out,
    AiQuestionContext ctx,
    OfflineQuestionAnalysis analysis, {
    required _OfflineIntent intent,
    required String userMessage,
    required AppLanguage lang,
  }) {
    final String lower = userMessage.toLowerCase();
    out.writeln(
      T.pick(
        pl: '**1. 🎯 Werdykt i Haczyk w 1 zdaniu:**',
        en: '**1. 🎯 Verdict & Exam Hook in 1 sentence:**',
        de: '**1. 🎯 Urteil & Prüfungsfalle in 1 Satz:**',
        uk: '**1. 🎯 Вердикт і пастка в 1 реченні:**',
        language: lang,
      ),
    );

    final String? localizedOfficial = _resolveOfficialExplanation(ctx, lang);
    final String hookSummary = _buildOneSentenceHook(
      ctx,
      analysis,
      localizedOfficial: localizedOfficial,
      lang: lang,
    );

    out.writeln(
      T.pick(
        pl: '**Poprawna odpowiedź: ${ctx.correctAnswerDisplay}** — $hookSummary',
        en: '**Correct answer: ${ctx.correctAnswerDisplay}** — $hookSummary',
        de: '**Richtige Antwort: ${ctx.correctAnswerDisplay}** — $hookSummary',
        uk: '**Правильна відповідь: ${ctx.correctAnswerDisplay}** — $hookSummary',
        language: lang,
      ),
    );

    if (ctx.didUserAnswerCorrectly == false && ctx.userAnswerDisplay != null) {
      out.writeln(
        T.pick(
          pl: 'Wybrałeś odpowiedź **${ctx.userAnswerDisplay}** — zwróć uwagę na główny haczyk egzaminatora poniżej.',
          en: 'You selected **${ctx.userAnswerDisplay}** — watch for the examiner’s hook below.',
          de: 'Du hast **${ctx.userAnswerDisplay}** gewählt — achte auf den folgenden Prüfungshaken.',
          uk: 'Ти обрав **${ctx.userAnswerDisplay}** — зверни увагу на головну пастку екзаменатора.',
          language: lang,
        ),
      );
    }

    if (lower.contains('mandat') ||
        lower.contains('punkty karne') ||
        lower.contains('taryfikator') ||
        lower.contains('kara') ||
        lower.contains('fine') ||
        lower.contains('strafe') ||
        lower.contains('штраф')) {
      out.writeln(
        T.pick(
          pl: '• **Taryfikator 2026:** Oprócz utraty **${ctx.points} pkt** na egzaminie, złamanie tego przepisu grozi mandatem do **1500–3000 zł (recydywa 2×)** oraz maksymalnie **15 pkt karnymi** za czyn (kasują się po **1 roku od opłacenia grzywny**!).',
          en: '• **2026 Tariff:** Beyond losing **${ctx.points} exam points**, violating this rule carries fines (doubled **2×** on repeat offense) and up to **15 penalty points** (expiring **1 year after paying the fine**!).',
          de: '• **Bußgeldkatalog 2026:** Neben **${ctx.points} Prüfungspunkten** drohen hohe Bußgelder (**2×** bei Wiederholung) und bis zu **15 Strafpunkte** (Verfall **1 Jahr nach Zahlung**).',
          uk: '• **Штрафи 2026:** Окрім втрати **${ctx.points} б.** на іспиті, порушення тягне штраф (**2×** при рецидиві) та до **15 штрафних балів** (діють **1 рік після оплати штрафу**).',
          language: lang,
        ),
      );
    }

    final String? mentionedOption = _extractMentionedOption(lower, ctx);
    if (mentionedOption != null) {
      out.writeln(
        T.pick(
          pl: '• **Dlaczego nie $mentionedOption:** Wyłącznie opcja **${ctx.correctAnswerDisplay}** spełnia rygor przepisu ${analysis.legalCitation.shortRef}.',
          en: '• **Why not $mentionedOption:** Only **${ctx.correctAnswerDisplay}** strictly satisfies ${analysis.legalCitation.shortRef}.',
          de: '• **Warum nicht $mentionedOption:** Nur **${ctx.correctAnswerDisplay}** erfüllt ${analysis.legalCitation.shortRef}.',
          uk: '• **Чому не $mentionedOption:** Лише варіант **${ctx.correctAnswerDisplay}** відповідає нормі ${analysis.legalCitation.shortRef}.',
          language: lang,
        ),
      );
    }

    if (analysis.hasWeightWarning3Pts) {
      out.writeln(
        T.pick(
          pl: '• **Waga 3 pkt:** Błąd w tym pytaniu zabiera aż połowę limitu błędów na egzaminie (próg zdania 68/74 pkt).',
          en: '• **3-pt weight:** Missing this uses half of your entire mistake budget (68/74 pts to pass).',
          de: '• **3-Pkt-Gewicht:** Ein Fehler kostet die Hälfte deines Fehlerbudgets (68/74 Pkt).',
          uk: '• **Вага 3 бали:** Помилка тут забирає половину ліміту помилок (поріг 68/74 б.).',
          language: lang,
        ),
      );
    }

    if (analysis.hasDoubleNegationTrap) {
      out.writeln(
        T.pick(
          pl: '• **Pułapka sformułowania („zabrania się / nie wolno / mimo”):** Przeczytaj dokładnie, czy pytanie pyta o zakaz, czy o wyjątek — odpowiedź **${ctx.correctAnswerDisplay}** odnosi się wprost do tego warunku.',
          en: '• **Wording trap („prohibited / not allowed / despite”):** Check carefully whether the question asks about the ban itself or an exception.',
          de: '• **Verneinungsfalle („verboten / nicht erlaubt / trotz”):** Prüfe genau, ob nach dem Verbot oder einer Ausnahme gefragt wird.',
          uk: '• **Пастка формулювання („забороняється / не дозволяється / попри”):** Уважно перевір, чи питання про саму заборону, чи про виняток.',
          language: lang,
        ),
      );
    }

    if (analysis.highlightedNumbers.isNotEmpty &&
        (intent == _OfflineIntent.examTrapsAdvice ||
            analysis.highlightedNumbers.length <= 3)) {
      final String joined = analysis.highlightedNumbers.take(4).join(', ');
      out.writeln(
        T.pick(
          pl: '• **Kluczowe wartości WORD:** **$joined** (komisja często zmienia jedną liczbę w bliźniaczych wariantach).',
          en: '• **Key WORD numbers:** **$joined** (exams frequently tweak a single digit).',
          de: '• **Wichtige Werte:** **$joined** (Prüfungsvarianten ändern oft eine Zahl).',
          uk: '• **Ключові цифри WORD:** **$joined** (у схожих питаннях часто змінюють одну цифру).',
          language: lang,
        ),
      );
    }

    if (analysis.primaryTopic != null &&
        intent == _OfflineIntent.examTrapsAdvice) {
      out.writeln(_pickRuleText(analysis.primaryTopic!.examTraps, lang));
    } else if (analysis.primaryTopic != null) {
      out.writeln(
        T.pick(
          pl: '**Po ludzku:** ${_pickRuleText(analysis.primaryTopic!.simpleExplanation, lang)}',
          en: '**In plain words:** ${_pickRuleText(analysis.primaryTopic!.simpleExplanation, lang)}',
          de: '**Einfach erklärt:** ${_pickRuleText(analysis.primaryTopic!.simpleExplanation, lang)}',
          uk: '**Простими словами:** ${_pickRuleText(analysis.primaryTopic!.simpleExplanation, lang)}',
          language: lang,
        ),
      );
    }
  }

  String _buildOneSentenceHook(
    AiQuestionContext ctx,
    OfflineQuestionAnalysis analysis, {
    required String? localizedOfficial,
    required AppLanguage lang,
  }) {
    if (localizedOfficial != null && localizedOfficial.trim().isNotEmpty) {
      return localizedOfficial.trim();
    }
    if (analysis.primaryTopic != null) {
      final String firstSentence =
          _pickRuleText(analysis.primaryTopic!.simpleExplanation, lang)
              .split(RegExp(r'(?<=[.!])\s+'))
              .first
              .trim();
      if (firstSentence.isNotEmpty) return firstSentence;
    }
    return T.pick(
      pl: 'egzaminator sprawdza bezwzględne stosowanie zasad pierwszeństwa i szczególnej ostrożności w dziale „${ctx.thematicCategory}”.',
      en: 'the examiner tests strict priority and caution rules in „${T.t(ctx.thematicCategory, language: lang)}”.',
      de: 'der Prüfer testet Vorfahrt und besondere Vorsicht im Bereich „${T.t(ctx.thematicCategory, language: lang)}”.',
      uk: 'екзаменатор перевіряє суворе дотримання пріоритету та особливої обережності у розділі „${T.t(ctx.thematicCategory, language: lang)}”.',
      language: lang,
    );
  }

  void _appendStep2SignsAndSignals(
    StringBuffer out,
    OfflineQuestionAnalysis analysis,
    AppLanguage lang,
  ) {
    out.writeln(
      T.pick(
        pl: '**2. 🛑 Znaki i Sygnały w tej sytuacji:**',
        en: '**2. 🛑 Road Signs & Signals in this situation:**',
        de: '**2. 🛑 Verkehrszeichen & Signale in dieser Situation:**',
        uk: '**2. 🛑 Дорожні знаки та сигнали у цій ситуації:**',
        language: lang,
      ),
    );

    final Map<String, RoadSignModel> byCode = <String, RoadSignModel>{
      for (final sign in analysis.resolvedSigns) sign.code.toUpperCase(): sign,
    };

    final List<String> lines = <String>[];
    for (final code in analysis.detectedSignCodes) {
      if (lines.length >= 4) break;
      final RoadSignModel? model = byCode[code.toUpperCase()];
      final String? desc = OfflineWordKnowledge.describeSign(
        code,
        model: model,
        language: lang,
      );
      if (desc != null && desc.isNotEmpty) {
        lines.add('• $desc');
      }
    }

    if (lines.isEmpty) {
      out.writeln(
        T.pick(
          pl: '• Brak konkretnych kodów znaków w treści pytania — w takiej sytuacji decydują **reguły ogólne PoRD** (hierarchia z Art. 5, zasada prawej ręki oraz szczególna ostrożność).',
          en: '• No specific sign codes detected — **general Polish Road Traffic Act rules** (Art. 5 hierarchy, right-hand rule, and caution) govern this situation.',
          de: '• Keine konkreten Zeichencodes erkannt — hier gelten die **allgemeinen StVO-Regeln** (Art. 5, Rechts-vor-Links, Vorsicht).',
          uk: '• Конкретних кодів знаків не виявлено — діють **загальні правила ПДР** (ієрархія ст. 5, правило правої руки та особлива обережність).',
          language: lang,
        ),
      );
      return;
    }

    for (final line in lines) {
      out.writeln(line);
    }
  }

  void _appendStep3LegalRule(
    StringBuffer out,
    AiQuestionContext ctx,
    OfflineQuestionAnalysis analysis, {
    required _OfflineIntent intent,
    required AppLanguage lang,
  }) {
    out.writeln(
      T.pick(
        pl: '**3. ⚖️ Przepis Prawa o ruchu drogowym:**',
        en: '**3. ⚖️ Polish Road Traffic Law (PoRD 2026):**',
        de: '**3. ⚖️ Polnisches Straßenverkehrsrecht (PoRD 2026):**',
        uk: '**3. ⚖️ Норма Закону про дорожній рух (PoRD 2026):**',
        language: lang,
      ),
    );

    out.writeln(
      T.pick(
        pl: '• **Podstawa prawna:** ${analysis.resolvedLawCitation} — *${analysis.legalCitation.topicSummary}*',
        en: '• **Legal basis:** ${analysis.resolvedLawCitation} — *${analysis.legalCitation.topicSummary}*',
        de: '• **Rechtsgrundlage:** ${analysis.resolvedLawCitation} — *${analysis.legalCitation.topicSummary}*',
        uk: '• **Правова підстава:** ${analysis.resolvedLawCitation} — *${analysis.legalCitation.topicSummary}*',
        language: lang,
      ),
    );

    if (analysis.primaryTopic != null) {
      out.writeln(_pickRuleText(analysis.primaryTopic!.legalDetails, lang));
    }

    if (analysis.secondaryTopic != null &&
        (intent == _OfflineIntent.trafficCodeArticle ||
            intent == _OfflineIntent.generalFollowUp)) {
      out.writeln(
        T.pick(
          pl: '• **Przepis powiązany (${analysis.secondaryTopic!.citedLaw}):** ${_pickRuleText(analysis.secondaryTopic!.simpleExplanation, lang)}',
          en: '• **Related rule (${analysis.secondaryTopic!.citedLaw}):** ${_pickRuleText(analysis.secondaryTopic!.simpleExplanation, lang)}',
          de: '• **Zusätzliche Vorschrift (${analysis.secondaryTopic!.citedLaw}):** ${_pickRuleText(analysis.secondaryTopic!.simpleExplanation, lang)}',
          uk: '• **Пов’язана норма (${analysis.secondaryTopic!.citedLaw}):** ${_pickRuleText(analysis.secondaryTopic!.simpleExplanation, lang)}',
          language: lang,
        ),
      );
    }
  }

  void _appendStep4PracticalCarTip(
    StringBuffer out,
    AiQuestionContext ctx,
    OfflineQuestionAnalysis analysis,
    AppLanguage lang,
  ) {
    out.writeln(
      T.pick(
        pl: '**4. 🚗 Wskazówka Praktyczna do Auta (od Instruktora OSK):**',
        en: '**4. 🚗 Practical Driving Tip (from OSK Instructor):**',
        de: '**4. 🚗 Praxistipp fürs Prüfungsauto (vom Fahrlehrer):**',
        uk: '**4. 🚗 Практична порада для авто (від інструктора OSK):**',
        language: lang,
      ),
    );

    if (analysis.primaryTopic != null) {
      out.writeln(_pickRuleText(analysis.primaryTopic!.practicalCarTip, lang));
      return;
    }

    out.writeln(
      T.pick(
        pl: 'Na egzaminie praktycznym w mieście w takiej sytuacji z wyprzedzeniem zdejmij nogę z gazu, wyraźnie rozejrzyj się w lusterkach i na boki (egzaminator ocenia obserwację drogi!) i wykonaj manewr płynnie bez wymuszania pierwszeństwa.',
        en: 'During the practical city exam, lift off the throttle early, visibly check mirrors and blind spots, and execute the maneuver smoothly without forcing priority.',
        de: 'In der praktischen Stadtprüfung früh Gas wegnehmen, sichtbar Spiegel und Seiten prüfen und flüssig ohne Vorfahrtsverletzung fahren.',
        uk: 'На практичному іспиті в місті завчасно зменш швидкість, демонстративно перевір дзеркала та сліпі зони і виконай маневр плавно без створення перешкоди.',
        language: lang,
      ),
    );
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
/// Konektor AI Instruktora korzystający z serwerowego proxy Cloud Functions (`askAiInstructor`).
///
/// Klucz API Gemini pozostaje wyłącznie po stronie serwera (`GEMINI_API_KEY` Secret).
/// Gdy Firebase jest niedostępny, użytkownik jest offline, niezalogowany lub przekroczy
/// dzienny limit zapytań, serwis automatycznie deleguje odpowiedź do [fallbackService].
class CloudProxyAiInstructorService implements AiInstructorService {
  static const int maxPromptLength = 2000;

  final FirebaseFunctions? _functions;
  final FirebaseAuth? _auth;
  final AiInstructorService fallbackService;
  final Duration timeout;

  @visibleForTesting
  final Future<Map<String, dynamic>> Function(
    String functionName,
    Map<String, dynamic> parameters,
  )? callOverride;

  CloudProxyAiInstructorService({
    FirebaseFunctions? functions,
    FirebaseAuth? auth,
    AiInstructorService? fallbackService,
    this.timeout = const Duration(seconds: 20),
    @visibleForTesting this.callOverride,
  })  : _functions = functions,
        _auth = auth,
        fallbackService = fallbackService ??
            OfflineRuleBasedAiInstructorService(
              signRepository: RoadSignRepository.instance.isInitialized
                  ? RoadSignRepository.instance
                  : null,
            );

  @override
  String get engineName => 'Gemini AI (Cloud Proxy)';

  @override
  Future<AiInstructorReply> ask({
    required AiQuestionContext context,
    required String userMessage,
    AiQuickPrompt? quickPrompt,
    List<AiChatMessage> history = const <AiChatMessage>[],
  }) async {
    if (callOverride == null && !FirebaseBootstrap.isAvailable) {
      return fallbackService.ask(
        context: context,
        userMessage: userMessage,
        quickPrompt: quickPrompt,
        history: history,
      );
    }

    if (callOverride == null) {
      try {
        final User? currentUser = (_auth ?? FirebaseAuth.instance).currentUser;
        if (currentUser == null) {
          return await fallbackService.ask(
            context: context,
            userMessage: userMessage,
            quickPrompt: quickPrompt,
            history: history,
          );
        }
      } catch (_) {
        return fallbackService.ask(
          context: context,
          userMessage: userMessage,
          quickPrompt: quickPrompt,
          history: history,
        );
      }
    }

    final String rawPrompt = userMessage.trim().isNotEmpty
        ? userMessage.trim()
        : (quickPrompt?.keyPl ?? 'Wyjaśnij to pytanie');
    final String boundedPrompt = rawPrompt.length > maxPromptLength
        ? rawPrompt.substring(0, maxPromptLength)
        : rawPrompt;

    final Map<String, dynamic> payload = buildCallablePayload(
      context: context,
      userMessage: boundedPrompt,
      quickPrompt: quickPrompt,
      history: history,
    );

    try {
      final Map<String, dynamic> data;
      if (callOverride != null) {
        data = await callOverride!('askAiInstructor', payload).timeout(timeout);
      } else {
        final HttpsCallable callable =
            (_functions ?? FirebaseFunctions.instance)
                .httpsCallable('askAiInstructor');
        final HttpsCallableResult<dynamic> result =
            await callable.call<dynamic>(payload).timeout(timeout);
        final Object? rawData = result.data;
        if (rawData is Map) {
          data = rawData.map<String, dynamic>(
            (Object? key, Object? value) =>
                MapEntry<String, dynamic>(key.toString(), value),
          );
        } else {
          data = <String, dynamic>{};
        }
      }

      final String replyText = ((data['text'] as String?) ?? '').trim();
      if (replyText.isEmpty) {
        throw const AiInstructorException(
          'Pusta odpowiedź z proxy Cloud Functions askAiInstructor.',
        );
      }

      final List<String> detectedSigns = OfflineWordKnowledge.extractSignCodes(
        '${context.questionTextPl ?? context.questionText} ${context.explanationPl} $replyText',
        includeSemantic: false,
      );
      final String? citedLaw =
          OfflineWordKnowledge.extractLawCitation(replyText);

      return AiInstructorReply(
        text: replyText,
        source: AiResponseSource.geminiOnline,
        citedLaw: citedLaw,
        detectedSignCodes: detectedSigns,
        createdAt: DateTime.now(),
      );
    } catch (error) {
      AppLogger.instance.info(
        'CloudProxyAiInstructorService',
        'Fallback do silnika offline PoRD 2026: $error',
      );
      return fallbackService.ask(
        context: context,
        userMessage: userMessage,
        quickPrompt: quickPrompt,
        history: history,
      );
    }
  }

  /// Buduje ładunek JSON dla Cloud Function `askAiInstructor`.
  @visibleForTesting
  static Map<String, dynamic> buildCallablePayload({
    required AiQuestionContext context,
    required String userMessage,
    AiQuickPrompt? quickPrompt,
    List<AiChatMessage> history = const <AiChatMessage>[],
  }) {
    final List<AiChatMessage> recentHistory = history.length > 8
        ? history.sublist(history.length - 8)
        : history;

    return <String, dynamic>{
      'prompt': userMessage,
      'languageCode': context.languageCode,
      if (quickPrompt != null) 'quickPrompt': quickPrompt.name,
      'context': <String, dynamic>{
        'questionId': context.questionId,
        'questionText': context.questionText,
        'correctAnswer': context.correctAnswerDisplay,
        'userAnswer': context.userAnswerDisplay,
        'points': context.points,
        'thematicCategory': context.thematicCategory,
        'explanationPl': context.explanationPl,
        'licenseCode': context.licenseCode ?? 'B',
        'options': context.labeledOptions
            .map((opt) => '${opt.label}: ${opt.text}')
            .toList(growable: false),
      },
      'history': <Map<String, dynamic>>[
        for (final AiChatMessage msg in recentHistory)
          <String, dynamic>{
            'isUser': msg.isUser,
            'text': msg.text,
          },
      ],
    };
  }
}

class GeminiAiInstructorService implements AiInstructorService {
  static const String envEndpointUrl = String.fromEnvironment(
    'GEMINI_API_ENDPOINT',
    defaultValue:
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent',
  );
  static const String defaultEndpointUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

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
  })  : _apiKey = (apiKey ?? '').trim(),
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
