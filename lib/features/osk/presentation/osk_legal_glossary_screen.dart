import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/services/question_tts_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/services/osk_foreign_student_bilingual_helper.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';

/// Interaktywny Słownik 100 Kluczowych Pojęć i Komend Egzaminatora WORD
/// dla obcokrajowców szkolących się w polskich szkołach jazdy (`PL ↔ UA / EN / DE`).
class OskLegalGlossaryScreen extends ConsumerStatefulWidget {
  final AppLanguage? initialForeignLanguage;
  final OskGlossarySection initialSection;
  final QuestionTtsService? ttsService;

  const OskLegalGlossaryScreen({
    super.key,
    this.initialForeignLanguage,
    this.initialSection = OskGlossarySection.signPlates,
    this.ttsService,
  });

  @override
  ConsumerState<OskLegalGlossaryScreen> createState() =>
      _OskLegalGlossaryScreenState();
}

class _OskLegalGlossaryScreenState
    extends ConsumerState<OskLegalGlossaryScreen> {
  late final QuestionTtsService _ttsService;
  final TextEditingController _searchController = TextEditingController();

  late AppLanguage _selectedLanguage;
  late OskGlossarySection _selectedSection;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _ttsService = widget.ttsService ?? QuestionTtsService.instance;
    final AppLanguage settingsLang = ref.read(appSettingsProvider).language;
    _selectedLanguage = widget.initialForeignLanguage ??
        OskForeignStudentBilingualHelper.resolveForeignLanguage(settingsLang);
    if (_selectedLanguage == AppLanguage.pl) {
      _selectedLanguage = AppLanguage.uk;
    }
    _selectedSection = widget.initialSection;
    _ttsService.isSpeakingListenable.addListener(_onTtsChanged);
    _ttsService.activeKeyListenable.addListener(_onTtsChanged);
  }

  @override
  void dispose() {
    _ttsService.isSpeakingListenable.removeListener(_onTtsChanged);
    _ttsService.activeKeyListenable.removeListener(_onTtsChanged);
    unawaited(_ttsService.stop());
    _searchController.dispose();
    super.dispose();
  }

  void _onTtsChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _selectLanguage(AppLanguage language) {
    if (language == AppLanguage.pl || _selectedLanguage == language) return;
    HapticService.selectionClick();
    setState(() {
      _selectedLanguage = language;
    });
  }

  void _selectSection(OskGlossarySection section) {
    if (_selectedSection == section) return;
    HapticService.selectionClick();
    setState(() {
      _selectedSection = section;
    });
  }

  Future<void> _speakPolishTerm(OskGlossaryTerm term) async {
    HapticService.selectionClick();
    await OskForeignStudentBilingualHelper.speakPolishCommand(
      term.polishTerm,
      ttsService: _ttsService,
      utteranceKey: 'osk_glossary_${term.id}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final List<OskGlossaryTerm> filteredTerms =
        OskForeignStudentBilingualHelper.searchTerms(
      _searchQuery,
      section: _selectedSection,
    );

    return Scaffold(
      key: const Key('osk_legal_glossary_screen'),
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Słownik Obcokrajowca WORD (${OskForeignStudentBilingualHelper.glossaryTerms.length} pojęć)',
              style: AppTypography.titleMedium.copyWith(
                color: colors.textPrimary,
              ),
            ),
            Text(
              'PL ↔ ${OskForeignStudentBilingualHelper.languageDisplayName(_selectedLanguage)}',
              style: AppTypography.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.border),
                ),
                child: Text(
                  '${filteredTerms.length} / ${OskForeignStudentBilingualHelper.termsForSection(_selectedSection).length}',
                  key: const Key('osk_glossary_count_badge'),
                  style: AppTypography.labelMedium.copyWith(
                    color: colors.primary,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool isDesktop = constraints.maxWidth >= 1024;
          return Column(
            children: [
              _buildFilterHeader(colors, isDesktop),
              Expanded(
                child: filteredTerms.isEmpty
                    ? _buildEmptyState(colors)
                    : _buildTermsList(colors, filteredTerms, isDesktop),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterHeader(AppColorExtension colors, bool isDesktop) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primaryContainer = isDark
        ? AppColors.primaryContainerDark
        : AppColors.primaryContainerLight;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 28 : 16,
        14,
        isDesktop ? 28 : 16,
        14,
      ),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Twój język:',
                    style: AppTypography.labelLarge.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  for (final AppLanguage lang
                      in OskForeignStudentBilingualHelper.foreignLanguages)
                    ChoiceChip(
                      key: Key('osk_glossary_lang_${lang.code}'),
                      label: Text(
                        OskForeignStudentBilingualHelper.languageFlagAndCode(
                          lang,
                        ),
                      ),
                      selected: _selectedLanguage == lang,
                      onSelected: (_) => _selectLanguage(lang),
                      selectedColor: primaryContainer,
                      labelStyle: AppTypography.labelLarge.copyWith(
                        color: _selectedLanguage == lang
                            ? colors.primary
                            : colors.textPrimary,
                      ),
                      side: BorderSide(
                        color: _selectedLanguage == lang
                            ? colors.primary
                            : colors.border,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('osk_glossary_search_input'),
                controller: _searchController,
                onChanged: (String value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
                decoration: InputDecoration(
                  hintText:
                      'Szukaj po polsku, w swoim języku lub kodzie znaku (np. STOP, B-36, olej)…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchQuery.isEmpty
                      ? null
                      : IconButton(
                          key: const Key('osk_glossary_search_clear'),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                            });
                          },
                          icon: const Icon(Icons.close_rounded),
                          tooltip: 'Wyczyść wyszukiwanie',
                        ),
                  filled: true,
                  fillColor: colors.surfaceElevated,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: colors.border),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: OskGlossarySection.values.map((
                  OskGlossarySection section,
                ) {
                  final bool isSelected = _selectedSection == section;
                  return ChoiceChip(
                    key: Key('osk_glossary_section_${section.id}'),
                    label: Text(
                      OskForeignStudentBilingualHelper.sectionTitle(
                        section,
                        _selectedLanguage,
                      ),
                    ),
                    selected: isSelected,
                    onSelected: (_) => _selectSection(section),
                    selectedColor: primaryContainer,
                    labelStyle: AppTypography.labelLarge.copyWith(
                      color: isSelected
                          ? colors.primary
                          : colors.textPrimary,
                    ),
                    side: BorderSide(
                      color: isSelected ? colors.primary : colors.border,
                    ),
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: 8),
              Text(
                OskForeignStudentBilingualHelper.sectionSubtitle(
                  _selectedSection,
                  _selectedLanguage,
                ),
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(AppColorExtension colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.translate_rounded,
              size: 48,
              color: colors.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              'Brak pasujących haseł w tej sekcji.',
              style: AppTypography.titleMedium.copyWith(
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Spróbuj innego słowa kluczowego lub przełącz zakładkę sekcji powyżej.',
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTermsList(
    AppColorExtension colors,
    List<OskGlossaryTerm> terms,
    bool isDesktop,
  ) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 28 : 16,
        vertical: 16,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: isDesktop
              ? _buildDesktopGrid(colors, terms)
              : Column(
                  children: [
                    for (int i = 0; i < terms.length; i++) ...[
                      _buildTermCard(colors, terms[i]),
                      if (i < terms.length - 1) const SizedBox(height: 12),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildDesktopGrid(
    AppColorExtension colors,
    List<OskGlossaryTerm> terms,
  ) {
    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < terms.length; i += 2) {
      final OskGlossaryTerm left = terms[i];
      final OskGlossaryTerm? right = i + 1 < terms.length ? terms[i + 1] : null;
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildTermCard(colors, left)),
                const SizedBox(width: 14),
                Expanded(
                  child: right == null
                      ? const SizedBox.shrink()
                      : _buildTermCard(colors, right),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _buildTermCard(AppColorExtension colors, OskGlossaryTerm term) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primaryContainer = isDark
        ? AppColors.primaryContainerDark
        : AppColors.primaryContainerLight;
    final String utteranceKey = 'osk_glossary_${term.id}';
    final bool isThisPlaying =
        _ttsService.isSpeaking && _ttsService.activeKey == utteranceKey;

    return Container(
      key: Key('osk_glossary_term_${term.id}'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isThisPlaying ? colors.primary : colors.border,
          width: isThisPlaying ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (term.relatedSignCode != null) ...[
                RoadSignBadge(
                  code: term.relatedSignCode!,
                  size: 48,
                  interactiveZoomOnTap: true,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      term.polishTerm,
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Wymowa: [${term.phoneticHint}]',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                key: Key('osk_glossary_tts_${term.id}'),
                onPressed: () => _speakPolishTerm(term),
                tooltip: isThisPlaying
                    ? 'Zatrzymaj wymowę PL'
                    : 'Odsłuchaj wymowę po polsku',
                icon: Icon(
                  isThisPlaying
                      ? Icons.stop_circle_outlined
                      : Icons.volume_up_rounded,
                  color: isThisPlaying ? colors.primary : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  OskForeignStudentBilingualHelper.languageFlagAndCode(
                    _selectedLanguage,
                  ),
                  style: AppTypography.labelSmall.copyWith(
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  term.translationFor(_selectedLanguage),
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            term.examContextFor(_selectedLanguage),
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textPrimary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'PL: ${term.examContextPl}',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
