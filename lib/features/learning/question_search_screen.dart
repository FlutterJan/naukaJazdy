import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/features/learning/question_screen.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/widgets/osk_lecturer_note_widgets.dart';
import 'package:nauka_jazdy/shared/widgets/answer_buttons.dart';
import 'package:nauka_jazdy/shared/widgets/app_card.dart';
import 'package:nauka_jazdy/shared/widgets/app_header.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:nauka_jazdy/shared/widgets/explanation_card.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Filtr typu pytania w globalnej wyszukiwarce bazy.
enum QuestionTypeFilter {
  yesNo,
  abc,
}

/// Filtr typu multimediów w globalnej wyszukiwarce bazy.
enum QuestionMediaFilter {
  videoOnly,
  imageOnly,
}

/// Filtr statusu kursanta w wyszukiwarce pytań.
enum QuestionStudentStatusFilter {
  wrong,
  unseen,
  favorite,
}

/// Popularne kody znaków drogowych dostępne jako szybkie filtry dla wykładowcy i kursanta.
const List<String> kQuickRoadSignFilterCodes = <String>[
  'A-7',
  'B-20',
  'D-40',
  'T-6a',
  'S-2',
  'P-4',
  'D-1',
  'B-36',
  'C-12',
  'A-5',
];

/// Kryteria filtrowania i wyszukiwania pytań w całej bazie `DANE1.csv`.
@immutable
class QuestionSearchCriteria {
  final String query;
  final int? pointsFilter;
  final QuestionTypeFilter? typeFilter;
  final QuestionMediaFilter? mediaFilter;
  final String? signCodeFilter;
  final QuestionStudentStatusFilter? statusFilter;

  const QuestionSearchCriteria({
    this.query = '',
    this.pointsFilter,
    this.typeFilter,
    this.mediaFilter,
    this.signCodeFilter,
    this.statusFilter,
  });

  bool get hasSignCode =>
      signCodeFilter != null && signCodeFilter!.trim().isNotEmpty;

  bool get hasFilters =>
      pointsFilter != null ||
      typeFilter != null ||
      mediaFilter != null ||
      hasSignCode ||
      statusFilter != null;

  bool get isEmpty => query.trim().isEmpty && !hasFilters;

  QuestionSearchCriteria copyWith({
    String? query,
    int? pointsFilter,
    bool clearPoints = false,
    QuestionTypeFilter? typeFilter,
    bool clearType = false,
    QuestionMediaFilter? mediaFilter,
    bool clearMedia = false,
    String? signCodeFilter,
    bool clearSignCode = false,
    QuestionStudentStatusFilter? statusFilter,
    bool clearStatus = false,
  }) {
    return QuestionSearchCriteria(
      query: query ?? this.query,
      pointsFilter: clearPoints ? null : (pointsFilter ?? this.pointsFilter),
      typeFilter: clearType ? null : (typeFilter ?? this.typeFilter),
      mediaFilter: clearMedia ? null : (mediaFilter ?? this.mediaFilter),
      signCodeFilter:
          clearSignCode ? null : (signCodeFilter ?? this.signCodeFilter),
      statusFilter: clearStatus ? null : (statusFilter ?? this.statusFilter),
    );
  }
}

/// Normalizuje tekst polski (małe litery + uproszczenie znaków diakrytycznych) na potrzeby wyszukiwania.
String normalizePolishForSearch(String input) {
  final lower = input.toLowerCase();
  final buffer = StringBuffer();
  for (int i = 0; i < lower.length; i++) {
    final ch = lower[i];
    switch (ch) {
      case 'ą':
        buffer.write('a');
      case 'ć':
        buffer.write('c');
      case 'ę':
        buffer.write('e');
      case 'ł':
        buffer.write('l');
      case 'ń':
        buffer.write('n');
      case 'ó':
        buffer.write('o');
      case 'ś':
        buffer.write('s');
      case 'ź':
      case 'ż':
        buffer.write('z');
      default:
        buffer.write(ch);
    }
  }
  return buffer.toString();
}

final RegExp _signCodeExtractRegex = RegExp(
  r'\b([A-G]|AT|BT|P|R|S|SB|ST|T|W)-\d+[a-z]?\b',
  caseSensitive: false,
);

bool _questionMatchesSignCode(QuestionModel q, String normalizedUpperSign) {
  if (QuestionRepository.instance.isInitialized) {
    final indexed = QuestionRepository.instance.getQuestionsForSignCode(
      normalizedUpperSign,
    );
    if (indexed.any((item) => item.id == q.id)) {
      return true;
    }
  }
  final combined =
      '${q.getQuestion('pl')} ${q.getAnswers('pl').join(' ')} ${q.explanationPl}';
  for (final match in _signCodeExtractRegex.allMatches(combined)) {
    if (match.group(0)?.toUpperCase() == normalizedUpperSign) {
      return true;
    }
  }
  return false;
}

/// Przeszukuje i filtruje całą bazę pytań (`DANE1.csv`) po numerze ID (`#6852` / `891`),
/// kodzie znaku drogowego (`A-7`, `B-20`, `T-6a`), wadze punktowej, części egzaminu,
/// statusie kursanta oraz treści/odpowiedziach/wyjaśnieniu w języku [languageCode].
List<QuestionModel> searchExamQuestions(
  Iterable<QuestionModel> source, {
  required QuestionSearchCriteria criteria,
  required String languageCode,
  String licenseCode = 'B',
  QuestionProgress Function(int questionId)? progressLookup,
  bool Function(int questionId)? favoriteLookup,
}) {
  final String trimmedQuery = criteria.query.trim();
  final bool startsWithHash = trimmedQuery.startsWith('#');
  final String strippedQuery =
      startsWithHash ? trimmedQuery.substring(1).trim() : trimmedQuery;
  final int? numericId = int.tryParse(strippedQuery);
  final String normalizedQuery = normalizePolishForSearch(strippedQuery);
  final List<String> tokens = normalizedQuery
      .split(RegExp(r'\s+'))
      .where((token) => token.isNotEmpty)
      .toList(growable: false);

  final String normalizedSign =
      criteria.signCodeFilter?.trim().toUpperCase() ?? '';
  final bool filterBySign = normalizedSign.isNotEmpty;

  final bool repoInitialized = QuestionRepository.instance.isInitialized;
  final bool usingRepoAll = repoInitialized &&
      identical(source, QuestionRepository.instance.allQuestions);

  // Błyskawiczne zawężenie kandydatów przez indeks z Promptu 88.
  Iterable<QuestionModel> effectiveSource = source;
  if (usingRepoAll) {
    if (numericId != null && !filterBySign && !criteria.hasFilters) {
      final exact = QuestionRepository.instance.getByOfficialQuestionNumber(
        numericId,
      );
      if (exact != null && startsWithHash) {
        return List<QuestionModel>.unmodifiable(<QuestionModel>[exact]);
      }
    }
    if (filterBySign) {
      effectiveSource = QuestionRepository.instance.searchQuestions(
        signCode: normalizedSign,
        pointsWeight: criteria.pointsFilter,
        isBasicPart: criteria.typeFilter == null
            ? null
            : criteria.typeFilter == QuestionTypeFilter.yesNo,
      );
    } else if (tokens.isNotEmpty && numericId == null) {
      effectiveSource = QuestionRepository.instance.searchQuestions(
        query: strippedQuery,
        pointsWeight: criteria.pointsFilter,
        isBasicPart: criteria.typeFilter == null
            ? null
            : criteria.typeFilter == QuestionTypeFilter.yesNo,
      );
    }
  }

  final bool progressReady = ProgressRepository.instance.isInitialized;
  QuestionProgress resolveProgress(int qId) {
    if (progressLookup != null) return progressLookup(qId);
    if (progressReady) {
      return ProgressRepository.instance.getQuestionProgress(licenseCode, qId);
    }
    return QuestionProgress.unseen(qId);
  }

  bool resolveFavorite(int qId) {
    if (favoriteLookup != null) return favoriteLookup(qId);
    if (progressReady) {
      return ProgressRepository.instance.isQuestionFavorite(
        qId,
        licenseCode: licenseCode,
      );
    }
    return false;
  }

  final List<({QuestionModel question, int rank})> matched = [];

  for (final q in effectiveSource) {
    if (criteria.pointsFilter != null && q.points != criteria.pointsFilter) {
      continue;
    }
    if (criteria.typeFilter == QuestionTypeFilter.yesNo && !q.isYesNo) {
      continue;
    }
    if (criteria.typeFilter == QuestionTypeFilter.abc && q.isYesNo) {
      continue;
    }
    if (criteria.mediaFilter == QuestionMediaFilter.videoOnly &&
        (q.mediaType != MediaType.video || q.mediaFileName.trim().isEmpty)) {
      continue;
    }
    if (criteria.mediaFilter == QuestionMediaFilter.imageOnly &&
        (q.mediaType != MediaType.image || q.mediaFileName.trim().isEmpty)) {
      continue;
    }
    if (filterBySign && !usingRepoAll && !_questionMatchesSignCode(q, normalizedSign)) {
      continue;
    }
    if (criteria.statusFilter != null) {
      switch (criteria.statusFilter!) {
        case QuestionStudentStatusFilter.wrong:
          if (resolveProgress(q.id).status != QuestionStatus.wrong) continue;
        case QuestionStudentStatusFilter.unseen:
          if (resolveProgress(q.id).status != QuestionStatus.unseen) continue;
        case QuestionStudentStatusFilter.favorite:
          if (!resolveFavorite(q.id)) continue;
      }
    }

    if (tokens.isEmpty) {
      matched.add((question: q, rank: 10));
      continue;
    }

    final String idStr = q.id.toString();
    if (numericId != null) {
      if (idStr == strippedQuery) {
        matched.add((question: q, rank: 0));
        continue;
      }
      if (idStr.startsWith(strippedQuery)) {
        matched.add((question: q, rank: 1));
        continue;
      }
      if (idStr.contains(strippedQuery)) {
        matched.add((question: q, rank: 2));
        continue;
      }
      if (startsWithHash) {
        continue;
      }
    }

    final String qText = normalizePolishForSearch(q.getQuestion(languageCode));
    final String answersText =
        normalizePolishForSearch(q.getAnswers(languageCode).join(' '));
    final String expText = normalizePolishForSearch(q.explanationPl);
    final String combined = '$idStr $qText $answersText $expText';

    bool allTokensMatch = true;
    for (final token in tokens) {
      final cleanToken = token.startsWith('#') ? token.substring(1) : token;
      if (cleanToken.isEmpty) continue;
      if (!combined.contains(cleanToken)) {
        allTokensMatch = false;
        break;
      }
    }
    if (!allTokensMatch) continue;

    int rank = 6;
    if (qText.contains(normalizedQuery)) {
      rank = 3;
    } else if (answersText.contains(normalizedQuery)) {
      rank = 4;
    } else if (expText.contains(normalizedQuery)) {
      rank = 5;
    }
    matched.add((question: q, rank: rank));
  }

  matched.sort((a, b) {
    final int rankCompare = a.rank.compareTo(b.rank);
    if (rankCompare != 0) return rankCompare;
    return a.question.id.compareTo(b.question.id);
  });

  return List<QuestionModel>.unmodifiable(matched.map((e) => e.question));
}

/// Ekran globalnego wyszukiwania pytań w całej bazie `DANE1.csv`.
class QuestionSearchScreen extends ConsumerStatefulWidget {
  final String initialQuery;

  const QuestionSearchScreen({
    super.key,
    this.initialQuery = '',
  });

  @override
  ConsumerState<QuestionSearchScreen> createState() =>
      _QuestionSearchScreenState();
}

class _QuestionSearchScreenState extends ConsumerState<QuestionSearchScreen> {
  late final TextEditingController _queryController;
  QuestionSearchCriteria _criteria = const QuestionSearchCriteria();

  bool _isLoading = true;
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    _queryController = TextEditingController(text: widget.initialQuery);
    if (widget.initialQuery.isNotEmpty) {
      _criteria = _criteria.copyWith(query: widget.initialQuery);
    }

    if (QuestionRepository.instance.isInitialized &&
        ProgressRepository.instance.isInitialized) {
      _isLoading = false;
    } else {
      _initializeRepos();
    }
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _initializeRepos() async {
    try {
      await Future.wait([
        QuestionRepository.instance.ensureInitialized(),
        ProgressRepository.instance.ensureInitialized(),
      ]);
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = error;
      });
    }
  }

  void _handleBack() {
    HapticService.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      router?.go('/learn');
    }
  }

  void _applySuggestion(String query) {
    HapticService.selectionClick();
    _queryController.text = query;
    _queryController.selection = TextSelection.fromPosition(
      TextPosition(offset: query.length),
    );
    setState(() {
      _criteria = _criteria.copyWith(query: query);
    });
  }

  Future<void> _openPreview(
    QuestionModel question,
    String licenseCode,
    String langCode,
  ) async {
    HapticService.lightImpact();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuestionPreviewScreen(
          question: question,
          licenseCode: licenseCode,
          languageCode: langCode,
        ),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _startFilteredTrainingSession(
    List<QuestionModel> questions,
    int licenseIndex,
  ) async {
    if (questions.isEmpty) return;
    HapticService.mediumImpact();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuestionScreen(
          kategoriaPrawaJazdy: licenseIndex,
          index: const <int>[],
          akutlanyIndexPyt: 0,
          indexKategorii: 0,
          questionIds: questions.map((q) => q.id).toList(growable: false),
        ),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leading: _SearchBackButton(onPressed: _handleBack),
        ),
        body: Center(
          child: CircularProgressIndicator(color: colors.primary),
        ),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leading: _SearchBackButton(onPressed: _handleBack),
        ),
        body: Center(
          child: Text(
            '${T.t("Błąd ładowania pytania")}: $_loadError',
            style: AppTypography.bodyLarge.copyWith(color: colors.textSecondary),
          ),
        ),
      );
    }

    final settings = ref.watch(appSettingsProvider);
    ref.watch(progressRevisionProvider);
    T.syncFromLanguage(settings.language);
    final String licenseCode = settings.licenseCategory.code;
    final int licenseIndex = settings.licenseCategory.index;
    final String langCode = settings.language.code;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leadingWidth: 60,
        leading: _SearchBackButton(onPressed: _handleBack),
        titleSpacing: 4,
        title: TextField(
          key: const Key('question_search_field'),
          controller: _queryController,
          onChanged: (value) {
            setState(() {
              _criteria = _criteria.copyWith(query: value);
            });
          },
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: T.t(
              'Szukaj #ID (np. #6852, 891), kodu znaku (A-7) lub treści...',
            ),
            prefixIcon: Icon(
              CupertinoIcons.search,
              size: 19,
              color: colors.textSecondary,
            ),
            suffixIcon: _criteria.query.isNotEmpty
                ? IconButton(
                    key: const Key('question_search_clear_button'),
                    tooltip: T.t('Wyczyść wyszukiwanie'),
                    onPressed: () {
                      _queryController.clear();
                      setState(() {
                        _criteria = _criteria.copyWith(query: '');
                      });
                    },
                    icon: Icon(
                      CupertinoIcons.clear_circled_solid,
                      size: 19,
                      color: colors.textSecondary,
                    ),
                  )
                : null,
            filled: true,
            fillColor: colors.surfaceElevated,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colors.primary, width: 1.5),
            ),
          ),
        ),
      ),
      body: FocusTraversalGroup(
        child: _QuestionSearchResultsPane(
          criteria: _criteria,
          languageCode: langCode,
          licenseCode: licenseCode,
          onCriteriaChanged: (next) => setState(() => _criteria = next),
          onSuggestionTap: _applySuggestion,
          onResultTap: (q) => _openPreview(q, licenseCode, langCode),
          onStartTrainingSession: (results) =>
              _startFilteredTrainingSession(results, licenseIndex),
        ),
      ),
    );
  }
}

/// Delegat wyszukiwania Flutter (`showSearch`) korzystający ze wspólnego silnika bazy `DANE1.csv`.
class QuestionSearchDelegate extends SearchDelegate<QuestionModel?> {
  final String languageCode;
  final String licenseCode;

  QuestionSearchCriteria _filters = const QuestionSearchCriteria();

  QuestionSearchDelegate({
    this.languageCode = 'pl',
    this.licenseCode = 'B',
  }) : super(
          searchFieldLabel: T.t(
            'Szukaj #ID (np. #893), pytania lub słowa kluczowego...',
          ),
        );

  @override
  List<Widget>? buildActions(BuildContext context) {
    return <Widget>[
      if (query.isNotEmpty)
        IconButton(
          tooltip: T.t('Wyczyść wyszukiwanie'),
          onPressed: () {
            query = '';
            showSuggestions(context);
          },
          icon: const Icon(Icons.clear_rounded),
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return _SearchBackButton(
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) => _buildBody(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildBody(context);

  Widget _buildBody(BuildContext context) {
    return StatefulBuilder(
      builder: (context, setInnerState) {
        final effective = _filters.copyWith(query: query);
        final int licenseIndex = LicenseCategory.values.indexWhere(
          (c) => c.code == licenseCode.trim().toUpperCase(),
        );
        return _QuestionSearchResultsPane(
          criteria: effective,
          languageCode: languageCode,
          licenseCode: licenseCode,
          onCriteriaChanged: (next) {
            setInnerState(() {
              _filters = next;
            });
          },
          onSuggestionTap: (suggested) {
            query = suggested;
            showResults(context);
          },
          onResultTap: (question) {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => QuestionPreviewScreen(
                  question: question,
                  licenseCode: licenseCode,
                  languageCode: languageCode,
                ),
              ),
            );
          },
          onStartTrainingSession: (results) {
            if (results.isEmpty) return;
            HapticService.mediumImpact();
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => QuestionScreen(
                  kategoriaPrawaJazdy: licenseIndex >= 0 ? licenseIndex : 0,
                  index: const <int>[],
                  akutlanyIndexPyt: 0,
                  indexKategorii: 0,
                  questionIds:
                      results.map((q) => q.id).toList(growable: false),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _QuestionSearchResultsPane extends StatelessWidget {
  final QuestionSearchCriteria criteria;
  final String languageCode;
  final String licenseCode;
  final ValueChanged<QuestionSearchCriteria> onCriteriaChanged;
  final ValueChanged<String> onSuggestionTap;
  final ValueChanged<QuestionModel> onResultTap;
  final ValueChanged<List<QuestionModel>> onStartTrainingSession;

  const _QuestionSearchResultsPane({
    required this.criteria,
    required this.languageCode,
    required this.licenseCode,
    required this.onCriteriaChanged,
    required this.onSuggestionTap,
    required this.onResultTap,
    required this.onStartTrainingSession,
  });

  static const List<String> _popularQueries = <String>[
    '#6852',
    '#893',
    'tramwaj',
    'zielona strzałka',
    'korytarz życia',
    'autostrada',
  ];

  Future<void> _showCustomSignCodeDialog(BuildContext context) async {
    final controller = TextEditingController(
      text: criteria.signCodeFilter ?? '',
    );
    final colors = context.appColors;
    final String? entered = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: colors.surfaceElevated,
          title: Text(
            T.t('Filtruj po kodzie znaku'),
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: TextField(
            key: const Key('search_custom_sign_input'),
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              hintText: T.t('Np. A-7, B-20, D-40, T-6a, S-2, P-4'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onSubmitted: (val) => Navigator.of(dialogContext).pop(val.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(T.t('Anuluj')),
            ),
            FilledButton(
              key: const Key('search_custom_sign_apply'),
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              child: Text(T.t('Zastosuj')),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (entered == null) return;
    if (entered.isEmpty) {
      onCriteriaChanged(criteria.copyWith(clearSignCode: true));
    } else {
      onCriteriaChanged(
        criteria.copyWith(signCodeFilter: entered.toUpperCase()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = rawWidth >= 1024
        ? math.min(rawWidth, 1040.0)
        : math.min(rawWidth, 720.0);

    final List<QuestionModel> allQuestions =
        QuestionRepository.instance.allQuestions;
    final List<QuestionModel> results = criteria.isEmpty
        ? const <QuestionModel>[]
        : searchExamQuestions(
            allQuestions,
            criteria: criteria,
            languageCode: languageCode,
            licenseCode: licenseCode,
          );

    final String? activeSignCode = criteria.signCodeFilter?.trim();
    final bool hasCustomSign = activeSignCode != null &&
        activeSignCode.isNotEmpty &&
        !kQuickRoadSignFilterCodes.any(
          (c) => c.toUpperCase() == activeSignCode.toUpperCase(),
        );

    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: uiWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Pasek 1: Waga punktowa + Część egzaminu + Multimedia
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                children: [
                  _FilterPillChip(
                    key: const Key('search_filter_pts_all'),
                    label: T.t('Wszystkie'),
                    selected: criteria.pointsFilter == null,
                    onTap: () {
                      onCriteriaChanged(
                        criteria.copyWith(clearPoints: true),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterPillChip(
                    key: const Key('search_filter_pts_3'),
                    label: T.t('🔥 3 punkty (Wysokie ryzyko)'),
                    selected: criteria.pointsFilter == 3,
                    onTap: () {
                      onCriteriaChanged(
                        criteria.pointsFilter == 3
                            ? criteria.copyWith(clearPoints: true)
                            : criteria.copyWith(pointsFilter: 3),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterPillChip(
                    key: const Key('search_filter_pts_2'),
                    label: T.t('2 punkty'),
                    selected: criteria.pointsFilter == 2,
                    onTap: () {
                      onCriteriaChanged(
                        criteria.pointsFilter == 2
                            ? criteria.copyWith(clearPoints: true)
                            : criteria.copyWith(pointsFilter: 2),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterPillChip(
                    key: const Key('search_filter_pts_1'),
                    label: T.t('1 punkt'),
                    selected: criteria.pointsFilter == 1,
                    onTap: () {
                      onCriteriaChanged(
                        criteria.pointsFilter == 1
                            ? criteria.copyWith(clearPoints: true)
                            : criteria.copyWith(pointsFilter: 1),
                      );
                    },
                  ),
                  const SizedBox(width: 12),
                  _FilterPillChip(
                    key: const Key('search_filter_type_yesno'),
                    label: T.t('Część podstawowa (TAK/NIE)'),
                    selected:
                        criteria.typeFilter == QuestionTypeFilter.yesNo,
                    onTap: () {
                      onCriteriaChanged(
                        criteria.typeFilter == QuestionTypeFilter.yesNo
                            ? criteria.copyWith(clearType: true)
                            : criteria.copyWith(
                                typeFilter: QuestionTypeFilter.yesNo,
                              ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterPillChip(
                    key: const Key('search_filter_type_abc'),
                    label: T.t('Część specjalistyczna (A/B/C)'),
                    selected: criteria.typeFilter == QuestionTypeFilter.abc,
                    onTap: () {
                      onCriteriaChanged(
                        criteria.typeFilter == QuestionTypeFilter.abc
                            ? criteria.copyWith(clearType: true)
                            : criteria.copyWith(
                                typeFilter: QuestionTypeFilter.abc,
                              ),
                      );
                    },
                  ),
                  const SizedBox(width: 12),
                  _FilterPillChip(
                    key: const Key('search_filter_media_video'),
                    label: T.t('Tylko filmy'),
                    selected: criteria.mediaFilter ==
                        QuestionMediaFilter.videoOnly,
                    onTap: () {
                      onCriteriaChanged(
                        criteria.mediaFilter == QuestionMediaFilter.videoOnly
                            ? criteria.copyWith(clearMedia: true)
                            : criteria.copyWith(
                                mediaFilter: QuestionMediaFilter.videoOnly,
                              ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterPillChip(
                    key: const Key('search_filter_media_image'),
                    label: T.t('Tylko zdjęcia'),
                    selected: criteria.mediaFilter ==
                        QuestionMediaFilter.imageOnly,
                    onTap: () {
                      onCriteriaChanged(
                        criteria.mediaFilter == QuestionMediaFilter.imageOnly
                            ? criteria.copyWith(clearMedia: true)
                            : criteria.copyWith(
                                mediaFilter: QuestionMediaFilter.imageOnly,
                              ),
                      );
                    },
                  ),
                ],
              ),
            ),
            // Pasek 2: Status kursanta + Kody znaków drogowych
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                children: [
                  _FilterPillChip(
                    key: const Key('search_filter_status_wrong'),
                    label: T.t('Moje błędne odpowiedzi'),
                    selected: criteria.statusFilter ==
                        QuestionStudentStatusFilter.wrong,
                    onTap: () {
                      onCriteriaChanged(
                        criteria.statusFilter ==
                                QuestionStudentStatusFilter.wrong
                            ? criteria.copyWith(clearStatus: true)
                            : criteria.copyWith(
                                statusFilter:
                                    QuestionStudentStatusFilter.wrong,
                              ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterPillChip(
                    key: const Key('search_filter_status_unseen'),
                    label: T.t('Jeszcze nierozwiązane'),
                    selected: criteria.statusFilter ==
                        QuestionStudentStatusFilter.unseen,
                    onTap: () {
                      onCriteriaChanged(
                        criteria.statusFilter ==
                                QuestionStudentStatusFilter.unseen
                            ? criteria.copyWith(clearStatus: true)
                            : criteria.copyWith(
                                statusFilter:
                                    QuestionStudentStatusFilter.unseen,
                              ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterPillChip(
                    key: const Key('search_filter_status_favorite'),
                    label: T.t('Ulubione'),
                    selected: criteria.statusFilter ==
                        QuestionStudentStatusFilter.favorite,
                    onTap: () {
                      onCriteriaChanged(
                        criteria.statusFilter ==
                                QuestionStudentStatusFilter.favorite
                            ? criteria.copyWith(clearStatus: true)
                            : criteria.copyWith(
                                statusFilter:
                                    QuestionStudentStatusFilter.favorite,
                              ),
                      );
                    },
                  ),
                  const SizedBox(width: 12),
                  for (final signCode in kQuickRoadSignFilterCodes) ...[
                    _FilterPillChip(
                      key: Key('search_filter_sign_$signCode'),
                      label: signCode,
                      selected: activeSignCode?.toUpperCase() ==
                          signCode.toUpperCase(),
                      onTap: () {
                        final isSelected = activeSignCode?.toUpperCase() ==
                            signCode.toUpperCase();
                        onCriteriaChanged(
                          isSelected
                              ? criteria.copyWith(clearSignCode: true)
                              : criteria.copyWith(signCodeFilter: signCode),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (hasCustomSign) ...[
                    _FilterPillChip(
                      key: Key('search_filter_sign_${activeSignCode.toUpperCase()}'),
                      label: activeSignCode.toUpperCase(),
                      selected: true,
                      onTap: () {
                        onCriteriaChanged(
                          criteria.copyWith(clearSignCode: true),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                  ActionChip(
                    key: const Key('search_filter_sign_custom_button'),
                    avatar: const Icon(Icons.traffic_rounded, size: 16),
                    label: Text(T.t('Inny znak...')),
                    onPressed: () => _showCustomSignCodeDialog(context),
                  ),
                  if (criteria.hasFilters) ...[
                    const SizedBox(width: 8),
                    ActionChip(
                      key: const Key('search_clear_filters'),
                      label: Text(T.t('Wyczyść filtry')),
                      onPressed: () {
                        HapticService.selectionClick();
                        onCriteriaChanged(
                          QuestionSearchCriteria(query: criteria.query),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            if (criteria.isEmpty)
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: colors.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  CupertinoIcons.search,
                                  color: colors.primary,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  T.tf(
                                    'Przeszukaj całą bazę ({count} pytań)',
                                    {'count': allQuestions.length},
                                  ),
                                  style: AppTypography.titleMedium.copyWith(
                                    color: colors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            T.t(
                              'Wpisz numer ID Ministerstwa (np. #6852, 891), wybierz kod znaku drogowego (A-7, B-20, T-6a), filtruj po wadze punktowej, części egzaminu lub swoim statusie nauki.',
                            ),
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.textSecondary,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            T.t('Popularne wyszukiwania'),
                            style: AppTypography.labelMedium.copyWith(
                              color: colors.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final example in _popularQueries)
                                ActionChip(
                                  label: Text(example),
                                  onPressed: () => onSuggestionTap(example),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      T.tf('Znaleziono: {count}', {'count': results.length}),
                      key: const Key('search_results_count'),
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (results.isNotEmpty)
                      FilledButton.icon(
                        key: const Key('start_filtered_training_session_button'),
                        onPressed: () => onStartTrainingSession(results),
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 20),
                        label: Text(
                          T.tf(
                            'Rozpocznij sesję treningową z znalezionych pytań ({count} pytań)',
                            {'count': results.length},
                          ),
                          style: AppTypography.labelMedium.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: results.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.search_off_rounded,
                                size: 48,
                                color: colors.textSecondary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                T.t('Brak pasujących pytań'),
                                style: AppTypography.titleMedium.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                T.t('Sprawdź pisownię albo poluzuj wybrane filtry.'),
                                textAlign: TextAlign.center,
                                style: AppTypography.bodySmall.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        itemCount: results.length,
                        itemBuilder: (context, index) {
                          final q = results[index];
                          return Padding(
                            key: ValueKey('search_result_row_${q.id}'),
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _SearchResultCard(
                              key: Key('search_result_${q.id}'),
                              question: q,
                              languageCode: languageCode,
                              query: criteria.query,
                              onTap: () => onResultTap(q),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SearchResultCard extends StatelessWidget {
  final QuestionModel question;
  final String languageCode;
  final String query;
  final VoidCallback onTap;

  const _SearchResultCard({
    super.key,
    required this.question,
    required this.languageCode,
    required this.query,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final ({Color fg, Color bg}) ptsColors = switch (question.points) {
      >= 3 => (fg: colors.error, bg: colors.errorSurface),
      2 => (fg: colors.warning, bg: colors.warningSurface),
      _ => (fg: colors.primary, bg: colors.primary.withValues(alpha: 0.12)),
    };

    final String qText = question.getQuestion(languageCode);
    final String normalizedQ = normalizePolishForSearch(query.trim());
    final bool showExplanationSnippet = normalizedQ.isNotEmpty &&
        question.explanationPl.trim().isNotEmpty &&
        normalizePolishForSearch(question.explanationPl)
            .contains(normalizedQ) &&
        !normalizePolishForSearch(qText).contains(normalizedQ);

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              child: _buildThumbnail(colors),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _MiniTag(
                      label: '#${question.id}',
                      fg: colors.textSecondary,
                      bg: colors.surfaceElevated,
                      borderColor: colors.border,
                    ),
                    _MiniTag(
                      label: T.tf('{points} pkt', {'points': question.points}),
                      fg: ptsColors.fg,
                      bg: ptsColors.bg,
                    ),
                    _MiniTag(
                      label: question.isYesNo ? T.t('Tak/Nie') : 'ABC',
                      fg: colors.textSecondary,
                      bg: colors.surfaceElevated,
                    ),
                    if (question.mediaType == MediaType.video)
                      _MiniTag(
                        label: T.t('Film'),
                        fg: colors.primary,
                        bg: colors.primary.withValues(alpha: 0.12),
                      )
                    else if (question.mediaType == MediaType.image)
                      _MiniTag(
                        label: T.t('Zdjęcie'),
                        fg: colors.secondary,
                        bg: colors.secondary.withValues(alpha: 0.12),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  qText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
                if (showExplanationSnippet) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${T.t('Wyjaśnienie:')} ${question.explanationPl}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: colors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            Icons.chevron_right_rounded,
            color: colors.textSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildThumbnail(AppColorExtension colors) {
    if (question.mediaType == MediaType.image &&
        question.mediaFileName.trim().isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: ExamMediaViewer.resolvePhotoUrl(question.mediaFileName),
        fit: BoxFit.cover,
        memCacheWidth: 168,
        placeholder: (_, __) => Icon(
          Icons.image_outlined,
          size: 22,
          color: colors.textSecondary,
        ),
        errorWidget: (_, __, ___) => Icon(
          Icons.broken_image_outlined,
          size: 22,
          color: colors.textSecondary,
        ),
      );
    }
    if (question.mediaType == MediaType.video) {
      return Icon(
        Icons.play_circle_fill_rounded,
        size: 26,
        color: colors.primary,
      );
    }
    return Icon(
      Icons.quiz_outlined,
      size: 22,
      color: colors.textSecondary,
    );
  }
}

class _MiniTag extends StatelessWidget {
  final String label;
  final Color fg;
  final Color bg;
  final Color? borderColor;

  const _MiniTag({
    required this.label,
    required this.fg,
    required this.bg,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _FilterPillChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPillChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        HapticService.selectionClick();
        onTap();
      },
      selectedColor: colors.primary.withValues(alpha: 0.14),
      backgroundColor: colors.surfaceElevated,
      side: BorderSide(
        color: selected ? colors.primary : colors.border,
      ),
      labelStyle: AppTypography.labelMedium.copyWith(
        color: selected ? colors.primary : colors.textSecondary,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      showCheckmark: false,
    );
  }
}

/// Ekran podglądu wyszukanego pytania z możliwością sprawdzenia odpowiedzi,
/// obejrzenia filmu/zdjęcia oraz dodania do ulubionych.
class QuestionPreviewScreen extends StatefulWidget {
  final QuestionModel question;
  final String licenseCode;
  final String languageCode;

  const QuestionPreviewScreen({
    super.key,
    required this.question,
    required this.licenseCode,
    required this.languageCode,
  });

  @override
  State<QuestionPreviewScreen> createState() => _QuestionPreviewScreenState();
}

class _QuestionPreviewScreenState extends State<QuestionPreviewScreen> {
  int? _selectedAnswer;
  bool? _isFavoriteOverride;

  bool get _isFavorite =>
      _isFavoriteOverride ??
      ProgressRepository.instance.isQuestionFavorite(
        widget.question.id,
        licenseCode: widget.licenseCode,
      );

  bool _isSelectionCorrect(int choice) {
    final normalized = widget.question.correctAnswer.trim();
    if (widget.question.isYesNo) {
      return (normalized == 'Tak' && choice == 2) ||
          (normalized == 'Nie' && choice == 1);
    }
    return (normalized == 'A' && choice == 1) ||
        (normalized == 'B' && choice == 2) ||
        (normalized == 'C' && choice == 3);
  }

  void _notifyProgressChanged() {
    try {
      ProviderScope.containerOf(context, listen: false)
          .read(progressRevisionProvider.notifier)
          .bump();
    } catch (_) {}
  }

  Future<void> _toggleFavorite() async {
    final nextFav = !_isFavorite;
    if (nextFav) {
      HapticService.mediumImpact();
    } else {
      HapticService.lightImpact();
    }
    setState(() {
      _isFavoriteOverride = nextFav;
    });

    await ProgressRepository.instance.setFavorite(
      licenseCode: widget.licenseCode,
      questionId: widget.question.id,
      isFavorite: nextFav,
      explanationHint: widget.question.explanationPl,
    );
    _notifyProgressChanged();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final q = widget.question;
    final double rawWidth = MediaQuery.of(context).size.width;
    final double uiWidth = math.min(rawWidth, 600.0);
    final List<String> answers = q.getAnswers(widget.languageCode);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leadingWidth: 60,
        leading: _SearchBackButton(
          onPressed: () {
            HapticService.lightImpact();
            Navigator.of(context).pop();
          },
        ),
        titleSpacing: 4,
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              T.tf('Pytanie #{id}', {'id': q.id}),
              style: AppTypography.titleMedium.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (q.thematicCategory.trim().isNotEmpty)
              Text(
                T.t(q.thematicCategory),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
          ],
        ),
        actions: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: q.points >= 3
                  ? colors.errorSurface
                  : q.points == 2
                      ? colors.warningSurface
                      : colors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              T.tf('{points} pkt', {'points': q.points}),
              style: AppTypography.labelMedium.copyWith(
                color: q.points >= 3
                    ? colors.error
                    : q.points == 2
                        ? colors.warning
                        : colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            key: const Key('preview_hint_button'),
            tooltip: T.t('Podpowiedź'),
            style: IconButton.styleFrom(
              backgroundColor: colors.warningSurface,
              foregroundColor: colors.warning,
            ),
            onPressed: () => showQuestionHintSheet(
              context,
              explanationPl: q.explanationPl,
              languageCode: widget.languageCode,
              points: q.points,
            ),
            icon: const Icon(Icons.lightbulb_rounded, size: 21),
          ),
          const SizedBox(width: 6),
          IconButton(
            key: const Key('preview_favorite_button'),
            tooltip: T.t('Zapisz do ulubionych'),
            style: IconButton.styleFrom(
              backgroundColor:
                  _isFavorite ? colors.errorSurface : colors.surfaceElevated,
              side: BorderSide(
                color: _isFavorite
                    ? colors.error.withValues(alpha: 0.45)
                    : colors.border,
              ),
            ),
            onPressed: _toggleFavorite,
            icon: Icon(
              _isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: _isFavorite ? colors.error : colors.textSecondary,
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              uiWidth * 0.04,
              12,
              uiWidth * 0.04,
              28,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExamMediaViewer(
                  key: ValueKey('preview_media_${q.id}'),
                  mediaFileName: q.mediaFileName,
                  mediaType: q.mediaType,
                ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: uiWidth * 0.02,
                    vertical: 18,
                  ),
                  child: Text(
                    q.getQuestion(widget.languageCode),
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyLarge.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w500,
                      height: 1.45,
                    ),
                  ),
                ),
                if (q.isYesNo)
                  YesNoAnswerBar(
                    selectedValue: _selectedAnswer,
                    correctAnswer: q.correctAnswer,
                    mode: AnswerMode.study,
                    onSelected: (choice) {
                      setState(() => _selectedAnswer = choice);
                    },
                  )
                else
                  AbcAnswerList(
                    options: <String>[
                      answers.isNotEmpty ? answers[0] : '',
                      answers.length > 1 ? answers[1] : '',
                      answers.length > 2 ? answers[2] : '',
                    ],
                    selectedValue: _selectedAnswer,
                    correctAnswer: q.correctAnswer,
                    mode: AnswerMode.study,
                    onSelected: (choice) {
                      setState(() => _selectedAnswer = choice);
                    },
                  ),
                OskLecturerNoteGoldCard(
                  questionId: q.id,
                  isVisible: _selectedAnswer != null,
                  onEditPressed: () {
                    showOskLecturerNoteEditorDialog(
                      context,
                      questionId: q.id,
                    );
                  },
                ),
                ExamExplanationCard(
                  isVisible: _selectedAnswer != null,
                  isCorrect: _selectedAnswer != null &&
                      _isSelectionCorrect(_selectedAnswer!),
                  points: q.points,
                  correctAnswerLabel: q.correctAnswer,
                  explanationPl: q.explanationPl,
                  languageCode: widget.languageCode,
                ),
                const SizedBox(height: 12),
                OskAddLecturerNoteButton(
                  questionId: q.id,
                ),
                if (q.licenseCategories.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Center(
                    child: Text(
                      T.tf(
                        'Kategorie: {cats}',
                        {'cats': q.licenseCategories.join(', ')},
                      ),
                      style: AppTypography.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchBackButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _SearchBackButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return AppBackButton(onPressed: onPressed);
  }
}

