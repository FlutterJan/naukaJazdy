import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/localization/app_localizations.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/media_preloader_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';

/// Moduł pełnej dostępności dla kursantów niesłyszących (Polski Język Migowy — PJM)
/// oraz osób z dysleksją i potrzebą czytania głosowego (TTS).
abstract final class PjmAndAccessibilitySupport {
  static const double dyslexiaLetterSpacing = 0.8;
  static const double dyslexiaWordSpacing = 2.2;
  static const double dyslexiaLineHeight = 1.65;

  /// Zwraca styl tekstu dostosowany do potrzeb osób z dysleksją
  /// (zwiększone odstępy między literami, wyrazami i wierszami).
  static TextStyle applyDyslexiaTextStyle(
    TextStyle base, {
    required bool enabled,
  }) {
    if (!enabled) return base;
    final double currentHeight = base.height ?? 1.35;
    return base.copyWith(
      letterSpacing: (base.letterSpacing ?? 0.0) + dyslexiaLetterSpacing,
      wordSpacing: (base.wordSpacing ?? 0.0) + dyslexiaWordSpacing,
      height: currentHeight < dyslexiaLineHeight
          ? dyslexiaLineHeight
          : currentHeight,
    );
  }

  /// Zwraca listę klipów wideo tłumacza PJM przypisanych do pytania w kolumnach 9..12 CSV.
  static List<PjmClipSpec> resolvePjmClips(QuestionModel question) {
    final clips = <PjmClipSpec>[];
    void addIfPresent(PjmClipTarget target, String labelKey, String? raw) {
      final trimmed = raw?.trim() ?? '';
      if (trimmed.isNotEmpty) {
        clips.add(
          PjmClipSpec(target: target, labelKey: labelKey, fileName: trimmed),
        );
      }
    }

    addIfPresent(PjmClipTarget.question, 'Pytanie', question.pjmQuestionMedia);
    addIfPresent(PjmClipTarget.answerA, 'A', question.pjmAnswerAMedia);
    addIfPresent(PjmClipTarget.answerB, 'B', question.pjmAnswerBMedia);
    addIfPresent(PjmClipTarget.answerC, 'C', question.pjmAnswerCMedia);
    return List<PjmClipSpec>.unmodifiable(clips);
  }

  /// Buduje czytelny opis statusu tłumaczenia PJM dla danego pytania.
  static String buildPjmAvailabilityLabel(QuestionModel question) {
    final clips = resolvePjmClips(question);
    if (clips.isEmpty) {
      return T.t('PJM: brak nagrania dla tego pytania');
    }
    return T.tf('PJM dostępny ({count})', {'count': clips.length});
  }
}

/// Pigułka przy pytaniu oznaczająca dostępność tłumaczenia Polskiego Języka Migowego (PJM).
class PjmTranslationAvailabilityBadge extends StatelessWidget {
  final QuestionModel question;
  final bool isPanelOpen;
  final VoidCallback? onTap;

  const PjmTranslationAvailabilityBadge({
    super.key,
    required this.question,
    this.isPanelOpen = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final clips = PjmAndAccessibilitySupport.resolvePjmClips(question);
    final bool hasPjm = question.hasPjmTranslation || clips.isNotEmpty;
    final Color accent = hasPjm ? colors.secondary : colors.textSecondary;
    final Color bg = hasPjm
        ? colors.secondary.withValues(alpha: isPanelOpen ? 0.22 : 0.12)
        : colors.surfaceElevated;
    final Color border = hasPjm
        ? colors.secondary.withValues(alpha: 0.45)
        : colors.border;

    final String label = hasPjm
        ? T.tf('🤟 Tłumaczenie PJM ({count})', {'count': clips.length})
        : T.t('🤟 Brak PJM dla tego pytania');

    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.sign_language_rounded,
            size: 15,
            color: accent,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: accent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    if (!hasPjm || onTap == null) {
      return Semantics(
        label: label,
        child: content,
      );
    }

    return Semantics(
      button: true,
      toggled: isPanelOpen,
      label: label,
      child: InkWell(
        key: const Key('pjm_availability_badge_button'),
        onTap: () {
          HapticService.selectionClick();
          onTap!();
        },
        borderRadius: BorderRadius.circular(999),
        child: content,
      ),
    );
  }
}

/// Dedykowany panel wideo tłumacza Polskiego Języka Migowego (PJM) wzorowany na
/// stanowisku państwowym w WORD dla osób niesłyszących.
class PjmInterpreterVideoPanel extends StatefulWidget {
  final QuestionModel question;
  final VoidCallback? onClose;
  final MediaPreloaderService? preloader;
  final ExamVideoControllerBuilder? videoControllerBuilder;
  final ExamVideoSurfaceBuilder? videoSurfaceBuilder;

  const PjmInterpreterVideoPanel({
    super.key,
    required this.question,
    this.onClose,
    this.preloader,
    this.videoControllerBuilder,
    this.videoSurfaceBuilder,
  });

  @override
  State<PjmInterpreterVideoPanel> createState() =>
      _PjmInterpreterVideoPanelState();
}

class _PjmInterpreterVideoPanelState extends State<PjmInterpreterVideoPanel> {
  int _selectedClipIndex = 0;

  @override
  void didUpdateWidget(covariant PjmInterpreterVideoPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.question.id != widget.question.id) {
      _selectedClipIndex = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final clips = PjmAndAccessibilitySupport.resolvePjmClips(widget.question);

    if (clips.isEmpty) {
      return Container(
        key: const Key('pjm_interpreter_panel_empty'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            Icon(
              Icons.sign_language_rounded,
              color: colors.textSecondary,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                T.t('To pytanie nie ma przypisanego nagrania wideo tłumacza PJM w bazie.'),
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
            if (widget.onClose != null)
              IconButton(
                tooltip: T.t('Zamknij panel PJM'),
                onPressed: widget.onClose,
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
          ],
        ),
      );
    }

    final int safeIndex = _selectedClipIndex.clamp(0, clips.length - 1);
    final PjmClipSpec activeClip = clips[safeIndex];

    return Semantics(
      container: true,
      label: T.t('Panel wideo tłumacza Polskiego Języka Migowego'),
      child: Container(
        key: const Key('pjm_interpreter_video_panel'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colors.secondary.withValues(alpha: 0.45),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.secondary.withValues(alpha: 0.08),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: colors.secondary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.sign_language_rounded,
                    size: 18,
                    color: colors.secondary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        T.t('🤟 Tłumacz PJM (WORD)'),
                        style: AppTypography.labelLarge.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        activeClip.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.onClose != null)
                  IconButton(
                    key: const Key('pjm_panel_close_button'),
                    tooltip: T.t('Ukryj panel PJM'),
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
              ],
            ),
            if (clips.length > 1) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (int i = 0; i < clips.length; i++)
                    ChoiceChip(
                      key: Key('pjm_clip_chip_${clips[i].target.name}'),
                      label: Text(T.t(clips[i].labelKey)),
                      selected: i == safeIndex,
                      onSelected: (_) {
                        HapticService.selectionClick();
                        setState(() => _selectedClipIndex = i);
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: ExamMediaViewer(
                  key: ValueKey('pjm_panel_video_${activeClip.fileName}'),
                  mediaFileName: activeClip.fileName,
                  mediaType: MediaType.video,
                  preloader: widget.preloader,
                  controllerBuilder: widget.videoControllerBuilder,
                  videoSurfaceBuilder: widget.videoSurfaceBuilder,
                  playTrigger: safeIndex,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Wyraźny przycisk czytania pytania i odpowiedzi na głos dla trybu przyjaznego dysleksji.
class DyslexiaReadAloudButton extends StatelessWidget {
  final bool isSpeaking;
  final VoidCallback onPressed;

  const DyslexiaReadAloudButton({
    super.key,
    required this.isSpeaking,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Color accent = colors.primary;

    return Semantics(
      button: true,
      toggled: isSpeaking,
      label: isSpeaking
          ? T.t('Zatrzymaj czytanie głosowe')
          : T.t('Przeczytaj pytanie i odpowiedzi na głos'),
      child: FilledButton.tonalIcon(
        key: const Key('dyslexia_read_aloud_button'),
        onPressed: () {
          HapticService.selectionClick();
          onPressed();
        },
        style: FilledButton.styleFrom(
          backgroundColor: isSpeaking
              ? accent.withValues(alpha: 0.2)
              : colors.surfaceElevated,
          foregroundColor: isSpeaking ? accent : colors.textPrimary,
          side: BorderSide(
            color: isSpeaking ? accent : colors.border,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: Icon(
          isSpeaking ? Icons.stop_circle_rounded : Icons.volume_up_rounded,
          size: 20,
        ),
        label: Text(
          isSpeaking
              ? T.t('⏹ Zatrzymaj czytanie')
              : T.t('🔊 Przeczytaj pytanie i odpowiedzi na głos'),
          style: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Szybkie przełączniki dostępności na górny pasek stanowiska egzaminacyjnego WORD na laptopie.
class AccessibilityModeQuickToggles extends ConsumerWidget {
  final bool compact;

  const AccessibilityModeQuickToggles({
    super.key,
    this.compact = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _QuickTogglePill(
          key: const Key('quick_toggle_pjm_mode'),
          icon: Icons.sign_language_rounded,
          label: compact ? T.t('🤟 PJM') : T.t('🤟 Tryb Polskiego Języka Migowego (PJM)'),
          tooltip: T.t('🤟 Tryb Polskiego Języka Migowego (PJM)'),
          active: settings.pjmModeEnabled,
          onTap: () {
            HapticService.selectionClick();
            notifier.setPjmModeEnabled(!settings.pjmModeEnabled);
          },
        ),
        _QuickTogglePill(
          key: const Key('quick_toggle_dyslexia_tts_mode'),
          icon: Icons.menu_book_rounded,
          label: compact
              ? T.t('📖 Dysleksja + TTS')
              : T.t('📖 Tryb Przyjazny Dysleksji i Czytanie Głosowe Pytań (TTS)'),
          tooltip: T.t(
            '📖 Tryb Przyjazny Dysleksji i Czytanie Głosowe Pytań (TTS)',
          ),
          active: settings.dyslexiaTtsModeEnabled,
          onTap: () {
            HapticService.selectionClick();
            notifier.setDyslexiaTtsModeEnabled(!settings.dyslexiaTtsModeEnabled);
          },
        ),
      ],
    );
  }
}

class _QuickTogglePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  const _QuickTogglePill({
    super.key,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Color fg = active ? colors.primary : colors.textSecondary;
    final Color bg = active
        ? colors.primary.withValues(alpha: 0.14)
        : colors.surfaceElevated;
    final Color border = active
        ? colors.primary.withValues(alpha: 0.45)
        : colors.border;

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        toggled: active,
        label: tooltip,
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: border),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: AppTypography.labelSmall.copyWith(
                      color: fg,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sekcja Ustawień Dostępności (PJM + Dysleksja & TTS) dla ekranu Profilu.
class AccessibilitySettingsCard extends ConsumerWidget {
  const AccessibilitySettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);

    return Card(
      key: const Key('accessibility_settings_card'),
      elevation: 0,
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
            child: Row(
              children: [
                Icon(Icons.accessibility_new_rounded, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    T.t('Dostępność (PJM i Dysleksja)'),
                    style: AppTypography.titleMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SwitchListTile(
            key: const Key('profile_pjm_mode_switch'),
            secondary: const Icon(Icons.sign_language_rounded),
            title: Text(
              T.t('🤟 Tryb Polskiego Języka Migowego (PJM)'),
              style: AppTypography.bodyLarge.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              T.t(
                'Wyświetla oznaczenie tłumaczenia PJM i panel wideo tłumacza przy pytaniach egzaminacyjnych.',
              ),
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
            value: settings.pjmModeEnabled,
            onChanged: (enabled) {
              HapticService.selectionClick();
              notifier.setPjmModeEnabled(enabled);
            },
          ),
          const Divider(height: 1),
          SwitchListTile(
            key: const Key('profile_dyslexia_tts_mode_switch'),
            secondary: const Icon(Icons.menu_book_rounded),
            title: Text(
              T.t('📖 Tryb Przyjazny Dysleksji i Czytanie Głosowe Pytań (TTS)'),
              style: AppTypography.bodyLarge.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              T.t(
                'Zwiększa odstępy między literami i wierszami oraz dodaje przycisk czytania pytania i odpowiedzi na głos.',
              ),
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
            value: settings.dyslexiaTtsModeEnabled,
            onChanged: (enabled) {
              HapticService.selectionClick();
              notifier.setDyslexiaTtsModeEnabled(enabled);
            },
          ),
        ],
      ),
    );
  }
}
