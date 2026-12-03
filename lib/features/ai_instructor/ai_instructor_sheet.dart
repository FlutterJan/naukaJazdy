import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/ai_instructor/models/ai_instructor_models.dart';
import 'package:nauka_jazdy/features/ai_instructor/services/ai_instructor_service.dart';
import 'package:nauka_jazdy/features/knowledge/services/legal_article_citation_resolver.dart';
import 'package:nauka_jazdy/features/signs/widgets/related_road_signs_strip.dart';
import 'package:nauka_jazdy/shared/widgets/explanation_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

export 'models/ai_instructor_models.dart';
export 'services/ai_instructor_service.dart';
export 'widgets/ask_ai_instructor_button.dart';

/// Otwiera nowoczesny dolny arkusz czatu Wirtualnego AI Instruktora WORD (`ModalBottomSheet`)
/// z automatycznie przekazanym pełnym kontekstem analizowanego pytania.
Future<void> showAiInstructorSheet(
  BuildContext context, {
  required AiQuestionContext questionContext,
  AiInstructorService? service,
}) {
  HapticService.selectionClick();
  AiInstructorService? resolvedService = service;
  if (resolvedService == null) {
    try {
      resolvedService = ProviderScope.containerOf(context, listen: false)
          .read(aiInstructorServiceProvider);
    } catch (_) {
      final offline = OfflineRuleBasedAiInstructorService(
        signRepository: RoadSignRepository.instance.isInitialized
            ? RoadSignRepository.instance
            : null,
      );
      resolvedService = FirebaseBootstrap.isAvailable
          ? CloudProxyAiInstructorService(fallbackService: offline)
          : offline;
    }
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => AiInstructorSheet(
      questionContext: questionContext,
      service: resolvedService!,
    ),
  );
}

/// Dolny arkusz czatu „Wirtualny AI Instruktor WORD” z kontekstem pytania,
/// 3 gotowymi przyciskami szybkich pytań oraz obsługą własnych zapytań kursanta.
class AiInstructorSheet extends StatefulWidget {
  final AiQuestionContext questionContext;
  final AiInstructorService service;

  const AiInstructorSheet({
    super.key,
    required this.questionContext,
    required this.service,
  });

  @override
  State<AiInstructorSheet> createState() => _AiInstructorSheetState();
}

class _AiInstructorSheetState extends State<AiInstructorSheet> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<AiChatMessage> _messages = <AiChatMessage>[];

  bool _isSending = false;
  bool _isContextExpanded = false;
  int _messageSeq = 0;

  @override
  void initState() {
    super.initState();
    _seedWelcomeMessage();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _seedWelcomeMessage() {
    final ctx = widget.questionContext;
    final AppLanguage lang = ctx.appLanguage;
    final bool? wasCorrect = ctx.didUserAnswerCorrectly;

    final String welcomeText;
    if (wasCorrect == false && ctx.userAnswerDisplay != null) {
      welcomeText = T.pick(
        pl: 'Cześć! Przeanalizowałem to pytanie (**${ctx.points} pkt**, dział: *${ctx.thematicCategory}*). '
            'Widzę odpowiedź **${ctx.userAnswerDisplay}** zamiast **${ctx.correctAnswerDisplay}**. '
            'Wybierz poniżej szybkie pytanie albo napisz własne — od razu wszystko rozjaśnię!',
        en: 'Hi! I have loaded this question (**${ctx.points} pts**, topic: *${T.t(ctx.thematicCategory, language: lang)}*). '
            'You picked **${ctx.userAnswerDisplay}** while the correct answer is **${ctx.correctAnswerDisplay}**. '
            'Tap any quick prompt below or ask your own question!',
        de: 'Hallo! Ich habe diese Frage (**${ctx.points} Pkt**, Bereich: *${T.t(ctx.thematicCategory, language: lang)}*) analysiert. '
            'Gewählt wurde **${ctx.userAnswerDisplay}**, richtig ist **${ctx.correctAnswerDisplay}**. '
            'Wähle unten eine Schnellfrage oder stelle deine eigene!',
        uk: 'Привіт! Я завантажив це питання (**${ctx.points} б.**, розділ: *${T.t(ctx.thematicCategory, language: lang)}*). '
            'Обрано **${ctx.userAnswerDisplay}**, правильна відповідь — **${ctx.correctAnswerDisplay}**. '
            'Натисни швидке запитання нижче або постав своє!',
        language: lang,
      );
    } else {
      welcomeText = T.pick(
        pl: 'Cześć! Jestem Twoim **AI Instruktorem WORD**. Mam już pełny kontekst tego pytania '
            '(**${ctx.points} pkt**, poprawna odp.: **${ctx.correctAnswerDisplay}**). '
            'Kliknij jedną z 3 podpowiedzi poniżej lub zapytaj mnie własnymi słowami!',
        en: 'Hi! I am your **WORD AI Instructor**. I already have the full context of this '
            'question (**${ctx.points} pts**, correct: **${ctx.correctAnswerDisplay}**). '
            'Pick one of the 3 quick prompts below or ask anything in your own words!',
        de: 'Hallo! Ich bin dein **WORD KI-Fahrlehrer** und kenne den gesamten Kontext dieser Frage '
            '(**${ctx.points} Pkt**, richtig: **${ctx.correctAnswerDisplay}**). '
            'Wähle eine der 3 Schnellfragen oder schreibe mir direkt!',
        uk: 'Привіт! Я твій **AI-інструктор WORD** і вже маю повний контекст цього питання '
            '(**${ctx.points} б.**, правильна відп.: **${ctx.correctAnswerDisplay}**). '
            'Обери одне з 3 швидких запитань нижче або напиши власне!',
        language: lang,
      );
    }

    _messages.add(
      AiChatMessage(
        id: 'welcome_${_messageSeq++}',
        isUser: false,
        text: welcomeText,
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<void> _sendPrompt({
    required String displayText,
    AiQuickPrompt? quickPrompt,
  }) async {
    final trimmed = displayText.trim();
    if (trimmed.isEmpty || _isSending) return;

    HapticService.lightImpact();
    _inputController.clear();

    final historySnapshot = List<AiChatMessage>.unmodifiable(
      _messages.skip(1).where((m) => !m.isError),
    );

    setState(() {
      _messages.add(
        AiChatMessage(
          id: 'u_${_messageSeq++}',
          isUser: true,
          text: trimmed,
          timestamp: DateTime.now(),
        ),
      );
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final AiInstructorReply reply = await widget.service.ask(
        context: widget.questionContext,
        userMessage: trimmed,
        quickPrompt: quickPrompt,
        history: historySnapshot,
      );
      if (!mounted) return;
      HapticService.selectionClick();
      setState(() {
        _isSending = false;
        _messages.add(
          AiChatMessage(
            id: 'ai_${_messageSeq++}',
            isUser: false,
            text: reply.text,
            source: reply.source,
            citedLaw: reply.citedLaw,
            detectedSignCodes: reply.detectedSignCodes,
            timestamp: reply.createdAt,
          ),
        );
      });
    } catch (_) {
      if (!mounted) return;
      HapticService.vibrate();
      setState(() {
        _isSending = false;
        _messages.add(
          AiChatMessage(
            id: 'err_${_messageSeq++}',
            isUser: false,
            text: T.t(
              'Nie udało się pobrać odpowiedzi AI. Spróbuj ponownie.',
              language: widget.questionContext.appLanguage,
            ),
            timestamp: DateTime.now(),
            isError: true,
          ),
        );
      });
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _resetConversation() {
    HapticService.selectionClick();
    setState(() {
      _messages.clear();
      _seedWelcomeMessage();
    });
  }

  void _showDetectedSignPreview(String signCode) {
    final repo = RoadSignRepository.instance;
    final RoadSignModel? sign =
        repo.isInitialized ? repo.getSignByCode(signCode) : null;
    final colors = context.appColors;
    final lang = widget.questionContext.appLanguage;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                sign?.code ?? signCode,
                style: AppTypography.titleSmall.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                sign?.getLocalizedName(lang.legacyIndex) ??
                    T.t('Wykryte znaki', language: lang),
                style: AppTypography.titleMedium,
              ),
            ),
          ],
        ),
        content: Text(
          sign == null
              ? signCode
              : (sign.legalRule.isNotEmpty
                  ? '${sign.descriptionPl}\n\n${sign.legalRule}'
                  : sign.descriptionPl),
          style: AppTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(T.t('Zamknij', language: lang)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final AppLanguage lang = widget.questionContext.appLanguage;
    T.syncFromLanguage(lang);
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bool isKeyboardOpen = bottomInset > 80;
    final bool isGeminiConfigured =
        widget.service is CloudProxyAiInstructorService ||
            widget.service is GeminiAiInstructorService;

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.keyI &&
            !HardwareKeyboard.instance.isControlPressed &&
            !HardwareKeyboard.instance.isMetaPressed &&
            !HardwareKeyboard.instance.isAltPressed &&
            FocusManager.instance.primaryFocus?.context?.widget
                is! EditableText) {
          Navigator.of(context).maybePop();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
      child: FractionallySizedBox(
        heightFactor: 0.90,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: Container(
              key: const Key('ai_instructor_sheet'),
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(26),
                ),
                border: Border(
                  top: BorderSide(
                    color: colors.proPurple.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  _SheetHeaderBar(
                    isGeminiEngine: isGeminiConfigured,
                    licenseCode: widget.questionContext.licenseCode,
                    language: lang,
                    canClear: _messages.length > 1 && !_isSending,
                    onClear: _resetConversation,
                    onClose: () => Navigator.of(context).pop(),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      itemCount: 1 + _messages.length + (_isSending ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _QuestionContextCard(
                              questionContext: widget.questionContext,
                              expanded: _isContextExpanded,
                              onToggleExpand: () => setState(
                                () => _isContextExpanded = !_isContextExpanded,
                              ),
                            ),
                          );
                        }

                        final int msgIdx = index - 1;
                        if (msgIdx < _messages.length) {
                          final message = _messages[msgIdx];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _ChatMessageBubble(
                              message: message,
                              language: lang,
                              onTapSignCode: _showDetectedSignPreview,
                            ),
                          );
                        }

                        return _TypingIndicatorBubble(language: lang);
                      },
                    ),
                  ),
                  if (!isKeyboardOpen)
                    _QuickPromptsStrip(
                      language: lang,
                      enabled: !_isSending,
                      onPromptSelected: (prompt) => _sendPrompt(
                        displayText: prompt.localizedLabel(language: lang),
                        quickPrompt: prompt,
                      ),
                    ),
                  _ChatComposerBar(
                    controller: _inputController,
                    language: lang,
                    isSending: _isSending,
                    onSend: () => _sendPrompt(displayText: _inputController.text),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _SheetHeaderBar extends StatelessWidget {
  final bool isGeminiEngine;
  final String? licenseCode;
  final AppLanguage language;
  final bool canClear;
  final VoidCallback onClear;
  final VoidCallback onClose;

  const _SheetHeaderBar({
    required this.isGeminiEngine,
    required this.licenseCode,
    required this.language,
    required this.canClear,
    required this.onClear,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final String engineLabel = isGeminiEngine
        ? T.t('Gemini AI • Online', language: language)
        : T.t('Silnik WORD • Offline', language: language);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              gradient: AppColors.proGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        T.t('Wirtualny AI Instruktor WORD', language: language),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        gradient: AppColors.proGradient,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'PRO',
                        style: AppTypography.labelSmall.copyWith(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isGeminiEngine
                              ? Icons.cloud_done_outlined
                              : Icons.offline_bolt_rounded,
                          size: 13,
                          color: isGeminiEngine
                              ? colors.proPurple
                              : colors.success,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            engineLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelSmall.copyWith(
                              color: colors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (licenseCode != null && licenseCode!.trim().isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          T.tf(
                            'Kat. {code}',
                            {'code': licenseCode!.trim().toUpperCase()},
                            language: language,
                          ),
                          style: AppTypography.labelSmall.copyWith(
                            color: colors.primary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (canClear)
            IconButton(
              key: const Key('ai_instructor_clear_button'),
              tooltip: T.t('Wyczyść rozmowę', language: language),
              onPressed: onClear,
              icon: const Icon(Icons.refresh_rounded, size: 20),
            ),
          IconButton(
            key: const Key('ai_instructor_close_button'),
            tooltip: T.t('Zamknij', language: language),
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }
}

class _QuestionContextCard extends StatelessWidget {
  final AiQuestionContext questionContext;
  final bool expanded;
  final VoidCallback onToggleExpand;

  const _QuestionContextCard({
    required this.questionContext,
    required this.expanded,
    required this.onToggleExpand,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final AppLanguage lang = questionContext.appLanguage;
    final Color pointsColor = switch (questionContext.points) {
      3 => colors.error,
      2 => colors.warning,
      _ => colors.primary,
    };
    final options = questionContext.labeledOptions;
    final String? normCorrect =
        AiQuestionContext.normalizeChoiceToken(questionContext.correctAnswer);
    final String? normUser = questionContext.userAnswer != null
        ? AiQuestionContext.normalizeChoiceToken(questionContext.userAnswer!)
        : null;

    return Container(
      key: const Key('ai_instructor_context_card'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _MiniBadge(
                label: questionContext.questionId != null
                    ? T.tf(
                        'Pytanie #{id}',
                        {'id': questionContext.questionId},
                        language: lang,
                      )
                    : T.t('Analizowane pytanie', language: lang),
                fg: colors.textPrimary,
                bg: colors.card,
              ),
              _MiniBadge(
                label: T.tf(
                  '{points} pkt',
                  {'points': questionContext.points},
                  language: lang,
                ),
                fg: pointsColor,
                bg: pointsColor.withValues(alpha: 0.14),
              ),
              if (questionContext.thematicCategory.isNotEmpty)
                _MiniBadge(
                  label: T.t(questionContext.thematicCategory, language: lang),
                  fg: colors.textSecondary,
                  bg: colors.card,
                ),
              _MiniBadge(
                label: T.tf(
                  'Poprawna odp.: {answer}',
                  {'answer': questionContext.correctAnswerDisplay},
                  language: lang,
                ),
                fg: colors.success,
                bg: colors.successSurface,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            questionContext.questionText,
            maxLines: expanded ? 12 : 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySmall.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          if (expanded) ...[
            const SizedBox(height: 10),
            Text(
              T.t('Warianty odpowiedzi', language: lang),
              style: AppTypography.labelSmall.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            for (final opt in options) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      opt.key == normCorrect
                          ? Icons.check_circle_rounded
                          : (opt.key == normUser
                              ? Icons.cancel_rounded
                              : Icons.radio_button_unchecked_rounded),
                      size: 15,
                      color: opt.key == normCorrect
                          ? colors.success
                          : (opt.key == normUser
                              ? colors.error
                              : colors.textSecondary),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        questionContext.isYesNo
                            ? opt.text
                            : '${opt.label}: ${opt.text}',
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.textPrimary,
                          fontWeight: opt.key == normCorrect
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              T.t('Oficjalne wyjaśnienie z bazy', language: lang),
              style: AppTypography.labelSmall.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              questionContext.explanationPl.isNotEmpty
                  ? questionContext.explanationPl
                  : T.t(
                      'Brak dodatkowego opisu w bazie CSV dla tego pytania.',
                      language: lang,
                    ),
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 8),
          LegalBasisPill(
            key: const Key('ai_instructor_legal_basis_pill'),
            text: LegalArticleCitationResolver.instance
                .resolve(
                  questionTextPl:
                      questionContext.questionTextPl ?? questionContext.questionText,
                  explanationPl: questionContext.explanationPl,
                  thematicCategory: questionContext.thematicCategory,
                )
                .localizedPill(lang.code),
          ),
          RelatedRoadSignsStrip.fromAiContext(
            aiContext: questionContext,
          ),
          const SizedBox(height: 6),
          InkWell(
            key: const Key('ai_context_toggle_button'),
            onTap: onToggleExpand,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    expanded
                        ? T.t('Ukryj szczegóły', language: lang)
                        : T.t('Pokaż pełny kontekst', language: lang),
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: colors.primary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final String label;
  final Color fg;
  final Color bg;

  const _MiniBadge({
    required this.label,
    required this.fg,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.labelSmall.copyWith(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ChatMessageBubble extends StatelessWidget {
  final AiChatMessage message;
  final AppLanguage language;
  final ValueChanged<String> onTapSignCode;

  const _ChatMessageBubble({
    required this.message,
    required this.language,
    required this.onTapSignCode,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    if (message.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(4),
              ),
            ),
            child: Text(
              message.text,
              style: AppTypography.bodyMedium.copyWith(
                color: Colors.white,
                height: 1.4,
              ),
            ),
          ),
        ),
      );
    }

    final Color bubbleBorder = message.isError
        ? colors.error.withValues(alpha: 0.45)
        : colors.proPurple.withValues(alpha: isDark ? 0.42 : 0.24);
    final Color bubbleBg = message.isError ? colors.errorSurface : colors.card;

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: bubbleBg,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomRight: Radius.circular(18),
              bottomLeft: Radius.circular(4),
            ),
            border: Border.all(color: bubbleBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FormattedAiText(
                text: message.text,
                baseStyle: AppTypography.bodyMedium.copyWith(
                  color: message.isError ? colors.error : colors.textPrimary,
                  height: 1.45,
                ),
              ),
              if (message.citedLaw != null ||
                  message.detectedSignCodes.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (message.citedLaw != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.11),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.book_fill,
                              size: 12,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                message.citedLaw!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelSmall.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    for (final code in message.detectedSignCodes.take(5))
                      InkWell(
                        onTap: () => onTapSignCode(code),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colors.warningSurface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: colors.warning.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.traffic_rounded,
                                size: 12,
                                color: colors.warning,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                code,
                                style: AppTypography.labelSmall.copyWith(
                                  color: colors.warning,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FormattedAiText extends StatelessWidget {
  final String text;
  final TextStyle baseStyle;

  static final RegExp _boldPattern = RegExp(r'\*\*(.+?)\*\*', dotAll: true);

  const _FormattedAiText({
    required this.text,
    required this.baseStyle,
  });

  @override
  Widget build(BuildContext context) {
    final List<TextSpan> spans = <TextSpan>[];
    int cursor = 0;

    for (final match in _boldPattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: baseStyle.copyWith(fontWeight: FontWeight.w800),
        ),
      );
      cursor = match.end;
    }

    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return SelectableText.rich(
      TextSpan(style: baseStyle, children: spans),
    );
  }
}

class _TypingIndicatorBubble extends StatelessWidget {
  final AppLanguage language;

  const _TypingIndicatorBubble({required this.language});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Align(
      key: const Key('ai_instructor_loading_indicator'),
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.proPurple.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: colors.proPurple,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              T.t('AI Instruktor analizuje pytanie...', language: language),
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickPromptsStrip extends StatelessWidget {
  final AppLanguage language;
  final bool enabled;
  final ValueChanged<AiQuickPrompt> onPromptSelected;

  const _QuickPromptsStrip({
    required this.language,
    required this.enabled,
    required this.onPromptSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color chipFg =
        isDark ? AppColors.onProContainerDark : AppColors.onProContainerLight;

    return Container(
      key: const Key('ai_instructor_quick_prompts'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      decoration: BoxDecoration(
        color: colors.surfaceElevated.withValues(alpha: 0.65),
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            T.t('Szybkie pytania (Quick Prompts)', language: language),
            style: AppTypography.labelSmall.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 6,
            runSpacing: 5,
            children: [
              for (final prompt in AiQuickPrompt.values)
                Material(
                  color: colors.proPurple.withValues(alpha: isDark ? 0.22 : 0.10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: colors.proPurple.withValues(alpha: 0.30),
                    ),
                  ),
                  child: InkWell(
                    key: Key('ai_quick_prompt_${prompt.name}'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: enabled ? () => onPromptSelected(prompt) : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 14,
                            color: chipFg,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              prompt.localizedLabel(language: language),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.labelSmall.copyWith(
                                color: chipFg,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChatComposerBar extends StatelessWidget {
  final TextEditingController controller;
  final AppLanguage language;
  final bool isSending;
  final VoidCallback onSend;

  const _ChatComposerBar({
    required this.controller,
    required this.language,
    required this.isSending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('ai_instructor_input_field'),
                  controller: controller,
                  enabled: !isSending,
                  minLines: 1,
                  maxLines: 3,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  decoration: InputDecoration(
                    hintText: T.t(
                      'Zadaj własne pytanie o to zadanie...',
                      language: language,
                    ),
                    filled: true,
                    fillColor: colors.surfaceElevated,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide(color: colors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide(color: colors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide(
                        color: colors.proPurple,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) {
                  final bool canSend =
                      !isSending && value.text.trim().isNotEmpty;
                  return Tooltip(
                    message: T.t('Wyślij pytanie', language: language),
                    child: Material(
                      color: Colors.transparent,
                      shape: const CircleBorder(),
                      child: Ink(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: canSend ? AppColors.proGradient : null,
                          color: canSend ? null : colors.surfaceElevated,
                          shape: BoxShape.circle,
                          border: canSend
                              ? null
                              : Border.all(color: colors.border),
                        ),
                        child: InkWell(
                          key: const Key('ai_instructor_send_button'),
                          customBorder: const CircleBorder(),
                          onTap: canSend ? onSend : null,
                          child: Icon(
                            Icons.send_rounded,
                            size: 20,
                            color: canSend ? Colors.white : colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
