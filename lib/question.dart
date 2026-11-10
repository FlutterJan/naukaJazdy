// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/shared/widgets/answer_buttons.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

class Question extends StatefulWidget {
  final int kategoriaPrawaJazdy;
  final List<int> index;
  final int akutlanyIndexPyt;
  final int indexKategorii;
  final List<int>? questionIds;

  const Question({
    super.key,
    required this.kategoriaPrawaJazdy,
    required this.index,
    required this.akutlanyIndexPyt,
    required this.indexKategorii,
    this.questionIds,
  });

  @override
  State<Question> createState() => _QuestionState();
}

class _QuestionState extends State<Question> {
  late Future<Map<String, dynamic>> _loadDataFuture;

  bool isYesNot = true;
  bool zmiana = false;
  int odpowiedz = 0;
  bool _hasMadeMistake = false;
  int _totalQuestionsCount = 0;
  List<String> dane = List.filled(10, "");

  bool isFavorite = false;
  bool _isMovingToNext = false;

  String get _currentLangCode => switch (T.aktualnyJezyk) {
        1 => 'en',
        2 => 'de',
        3 => 'uk',
        _ => 'pl',
      };

  List<String> _questionToLegacyArray(QuestionModel question) {
    final String langCode = _currentLangCode;
    final List<String> localizedAnswers = question.getAnswers(langCode);
    return <String>[
      question.getQuestion(langCode),
      question.correctAnswer,
      question.mediaFileName,
      question.mediaType == MediaType.video ? 'film' : 'zdjecie',
      localizedAnswers.isNotEmpty ? localizedAnswers[0] : '',
      localizedAnswers.length > 1 ? localizedAnswers[1] : '',
      localizedAnswers.length > 2 ? localizedAnswers[2] : '',
      question.id.toString(),
      question.explanationPl,
      question.lp.toString(),
    ];
  }

  Future<Map<String, dynamic>> _loadAllQuestionData() async {
    await Future.wait([
      QuestionRepository.instance.ensureInitialized(),
      ProgressRepository.instance.ensureInitialized(),
    ]);

    final String licenseCode =
        UserProgressModel.licenseCodeForIndex(widget.kategoriaPrawaJazdy);
    QuestionModel? question;
    int totalCount = 0;

    if (widget.questionIds != null && widget.questionIds!.isNotEmpty) {
      totalCount = widget.questionIds!.length;
      final int safePos = (widget.akutlanyIndexPyt >= 0 &&
              widget.akutlanyIndexPyt < widget.questionIds!.length)
          ? widget.akutlanyIndexPyt
          : 0;
      question = QuestionRepository.instance
          .getQuestionById(widget.questionIds![safePos]);
    } else if (widget.index.isNotEmpty) {
      totalCount = widget.index.length;
      final categoryQuestions = QuestionRepository.instance
          .getAllQuestionsForThematicCategory(widget.indexKategorii);
      final int safePos = (widget.akutlanyIndexPyt >= 0 &&
              widget.akutlanyIndexPyt < widget.index.length)
          ? widget.akutlanyIndexPyt
          : 0;
      final int rowIndex = widget.index[safePos];
      if (rowIndex >= 0 && rowIndex < categoryQuestions.length) {
        question = categoryQuestions[rowIndex];
      }
    } else {
      final categoryQuestions = QuestionRepository.instance
          .getQuestionsForThematicCategory(widget.indexKategorii, licenseCode);
      totalCount = categoryQuestions.length;
      if (categoryQuestions.isNotEmpty) {
        final int safePos = (widget.akutlanyIndexPyt >= 0 &&
                widget.akutlanyIndexPyt < categoryQuestions.length)
            ? widget.akutlanyIndexPyt
            : 0;
        question = categoryQuestions[safePos];
      }
    }

    _totalQuestionsCount = totalCount;

    final List<String> loadedDane = question != null
        ? _questionToLegacyArray(question)
        : List<String>.filled(10, '');

    final bool savedFavorite = question != null &&
        ProgressRepository.instance.isQuestionFavorite(
          question.id,
          licenseCode: licenseCode,
        );

    return {
      'dane': loadedDane,
      'isFavorite': savedFavorite,
    };
  }

  Future<void> _saveNextQuestionProgress() async {
    final int total = _totalQuestionsCount > 0
        ? _totalQuestionsCount
        : (widget.questionIds?.length ?? widget.index.length);
    int nextIndex = widget.akutlanyIndexPyt + 1;
    if (total <= 0 || nextIndex >= total) {
      nextIndex = 0;
    }

    await ProgressRepository.instance.saveLastQuestionIndex(
      widget.indexKategorii,
      widget.kategoriaPrawaJazdy,
      nextIndex,
    );
  }

  Future<void> _saveCurrentProgressIndex() async {
    await ProgressRepository.instance.saveLastQuestionIndex(
      widget.indexKategorii,
      widget.kategoriaPrawaJazdy,
      widget.akutlanyIndexPyt,
    );
  }

  void _notifyProgressChanged() {
    try {
      ProviderScope.containerOf(context, listen: false)
          .read(progressRevisionProvider.notifier)
          .bump();
    } catch (_) {
      // Ignorujemy brak ProviderScope w izolowanych testach.
    }
  }

  bool _isSelectionCorrect(
    int selectedValue,
    String correctAnswer,
    bool yesNo,
  ) {
    final normalized = correctAnswer.trim();
    if (yesNo) {
      return (normalized == 'Tak' && selectedValue == 2) ||
          (normalized == 'Nie' && selectedValue == 1);
    }
    return (normalized == 'A' && selectedValue == 1) ||
        (normalized == 'B' && selectedValue == 2) ||
        (normalized == 'C' && selectedValue == 3);
  }

  void _handleAnswerSelection(int newValue) {
    final bool correctChoice = _isSelectionCorrect(newValue, dane[1], isYesNot);
    setState(() {
      if (odpowiedz == 0 && !correctChoice) {
        _hasMadeMistake = true;
      }
      odpowiedz = newValue;
    });
  }

  @override
  void initState() {
    super.initState();
    _loadDataFuture = _loadAllQuestionData();
  }

  @override
  void dispose() {
    if (!_isMovingToNext) {
      _saveCurrentProgressIndex();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // --- SKALOWANIE DLA TABLETU ---
    double rawWidth = MediaQuery.of(context).size.width;
    double rawHeight = MediaQuery.of(context).size.height;
    // Ustalamy maksymalną szerokość treści na 600px, reszta to tło
    double uiWidth = rawWidth > 600 ? 600 : rawWidth;
    final colors = context.appColors;

    return Scaffold(
      backgroundColor: colors.background,
      body: FutureBuilder<Map<String, dynamic>>(
        future: _loadDataFuture,
        builder: (BuildContext context,
            AsyncSnapshot<Map<String, dynamic>> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Scaffold(
              backgroundColor: colors.background,
            );
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return Scaffold(
              body: Center(
                child:
                    Text('${T.t("Błąd ładowania pytania")}: ${snapshot.error}'),
              ),
            );
          }

          final allData = snapshot.data!;
          dane = allData['dane'] as List<String>;
          final bool loadedFavorite = allData['isFavorite'] as bool? ?? false;

          if (!zmiana) {
            isFavorite = loadedFavorite;
          }

          String odpowiedz1 = dane[4];
          String odpowiedz2 = dane[5];
          String odpowiedz3 = dane[6];

          String pytanie = dane[0];
          String odpowiedzString = dane[1];
          String nrPytania = dane[7];
          if (dane[1].contains("Tak") || dane[1].contains("Nie")) {
            isYesNot = true;
          } else {
            isYesNot = false;
          }

          return Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              leading: IconButton(
                icon: Container(
                    margin: const EdgeInsets.only(left: 8),
                    child: const Icon(Icons.arrow_back_ios)),
                onPressed: () async {
                  _isMovingToNext = true;
                  await _saveCurrentProgressIndex();
                  if (!context.mounted) return;
                  if (GoRouter.maybeOf(context)?.canPop() ?? false) {
                    context.pop();
                  } else {
                    GoRouter.maybeOf(context)?.go('/learn');
                  }
                },
              ),
              actions: [
                Container(
                  margin: EdgeInsets.only(
                      right: rawWidth *
                          0.05), // Tu zostawiamy rawWidth, żeby było przy krawędzi
                  child: IconButton(
                    style: ButtonStyle(
                      backgroundColor: WidgetStateProperty.all<Color>(
                          const Color.fromARGB(60, 233, 9, 9)),
                      shape: WidgetStateProperty.all<RoundedRectangleBorder>(
                        RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(50.0),
                        ),
                      ),
                    ),
                    onPressed: () async {
                      final bool newFavorite = !isFavorite;
                      if (newFavorite) {
                        HapticService.mediumImpact();
                      } else {
                        HapticService.lightImpact();
                      }
                      setState(() {
                        isFavorite = newFavorite;
                        zmiana = true;
                      });
                      final int? questionId = int.tryParse(nrPytania);
                      if (questionId != null) {
                        final String licenseCode =
                            UserProgressModel.licenseCodeForIndex(
                                widget.kategoriaPrawaJazdy);
                        await ProgressRepository.instance.setFavorite(
                          licenseCode: licenseCode,
                          questionId: questionId,
                          isFavorite: newFavorite,
                          explanationHint: dane[8],
                        );
                        _notifyProgressChanged();
                      }
                    },
                    icon: Icon(
                      Icons.favorite,
                      color: isFavorite ? Colors.red : Colors.white,
                    ),
                  ),
                )
              ],
              backgroundColor: colors.background,
              toolbarHeight: rawHeight * 0.05,
            ),
            backgroundColor: colors.background,
            // Główny kontener centrujący i ograniczający szerokość
            body: Center(
              child: SizedBox(
                width: uiWidth,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      SizedBox(height: rawHeight * 0.01),
                      ExamMediaViewer(
                        mediaFileName: dane[2],
                        mediaType: dane[3] == 'film'
                            ? MediaType.video
                            : (dane[2].isEmpty
                                ? MediaType.none
                                : MediaType.image),
                        margin: EdgeInsets.symmetric(
                          horizontal: uiWidth * 0.04,
                          vertical: uiWidth * 0.02,
                        ),
                      ),
                      Container(
                        margin: EdgeInsets.all(uiWidth * 0.05),
                        child: Text(
                          pytanie,
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyLarge.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      SizedBox(height: rawHeight * 0.015),
                      Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: uiWidth * 0.04),
                        child: isYesNot
                            ? YesNoAnswerBar(
                                selectedValue:
                                    odpowiedz == 0 ? null : odpowiedz,
                                correctAnswer: odpowiedzString,
                                mode: AnswerMode.study,
                                onSelected: _handleAnswerSelection,
                              )
                            : AbcAnswerList(
                                options: [odpowiedz1, odpowiedz2, odpowiedz3],
                                selectedValue:
                                    odpowiedz == 0 ? null : odpowiedz,
                                correctAnswer: odpowiedzString,
                                mode: AnswerMode.study,
                                onSelected: _handleAnswerSelection,
                              ),
                      ),
                      SizedBox(
                        height: isYesNot ? rawHeight * 0.08 : rawHeight * 0.02,
                      ),
                      Container(
                        height: uiWidth * 0.2,
                        width: uiWidth * 0.2,
                        decoration: BoxDecoration(
                          boxShadow: [
                            BoxShadow(
                              color: odpowiedz == 0
                                  ? Colors.black.withOpacity(0)
                                  : Colors.black.withOpacity(0.2),
                              spreadRadius: 1,
                              blurRadius: 5,
                              offset: const Offset(0, 1),
                            ),
                          ],
                          color: odpowiedz == 0
                              ? const Color.fromARGB(255, 245, 245, 245)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(50.0),
                        ),
                        child: IconButton(
                          onPressed: () async {
                            if (odpowiedz != 0 && nrPytania.isNotEmpty) {
                              setState(() {
                                _isMovingToNext = true;
                              });

                              final int? questionId = int.tryParse(nrPytania);
                              if (questionId != null) {
                                final String licenseCode =
                                    UserProgressModel.licenseCodeForIndex(
                                        widget.kategoriaPrawaJazdy);
                                final bool isCorrect = !_hasMadeMistake &&
                                    _isSelectionCorrect(
                                        odpowiedz, odpowiedzString, isYesNot);
                                await ProgressRepository.instance
                                    .recordQuestionAnswer(
                                  licenseCode: licenseCode,
                                  questionId: questionId,
                                  isCorrect: isCorrect,
                                );
                              }

                              await _saveNextQuestionProgress();
                              _notifyProgressChanged();

                              final int total = _totalQuestionsCount > 0
                                  ? _totalQuestionsCount
                                  : (widget.questionIds?.length ??
                                      widget.index.length);
                              if (!context.mounted) return;
                              if (widget.akutlanyIndexPyt >= total - 1) {
                                context.pushReplacement(
                                    '/learn/congratulations');
                              } else {
                                context.pushReplacement(
                                  '/learn/category/${widget.indexKategorii}?q=${widget.akutlanyIndexPyt + 1}',
                                  extra: QuestionRouteArgs(
                                    kategoriaPrawaJazdy:
                                        widget.kategoriaPrawaJazdy,
                                    index: widget.index,
                                    questionIds: widget.questionIds,
                                    currentPos: widget.akutlanyIndexPyt + 1,
                                  ),
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.arrow_forward),
                          color: odpowiedz == 0
                              ? const Color.fromARGB(100, 30, 29, 29)
                              : const Color.fromARGB(190, 30, 29, 29),
                          iconSize: uiWidth * 0.08,
                        ),
                      ),
                      SizedBox(height: rawHeight * 0.0075),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            margin: EdgeInsets.only(
                                top: uiWidth * 0.015, left: uiWidth * 0.055),
                            child: Text(
                              "${T.t('Pytanie:')}\n#$nrPytania",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontStyle: FontStyle.italic,
                                fontFamily: "Inter",
                                fontWeight: FontWeight.w200,
                                color: const Color.fromARGB(150, 30, 30, 30),
                                fontSize: uiWidth * 0.025,
                              ),
                            ),
                          ),
                          Container(
                              margin: EdgeInsets.only(
                                  top: uiWidth * 0.015, right: uiWidth * 0.055),
                              child: IconButton(
                                  style: ButtonStyle(
                                    overlayColor: WidgetStateProperty.all<
                                            Color?>(
                                        const Color.fromARGB(100, 255, 208, 0)),
                                    backgroundColor: WidgetStateProperty.all<
                                            Color>(
                                        const Color.fromARGB(75, 255, 213, 98)),
                                    shape: WidgetStateProperty.all<
                                        RoundedRectangleBorder>(
                                      RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(50.0),
                                      ),
                                    ),
                                  ),
                                  onPressed: () {
                                    // Tymczasowy fallback zwracający tekst z dane[8] po usunięciu paczki translator
                                    final String hintText =
                                        dane.length > 8 ? dane[8] : '';

                                    showModalBottomSheet(
                                        backgroundColor: Colors.transparent,
                                        isScrollControlled: true,
                                        context: context,
                                        builder: (ctx) => Container(
                                            width:
                                                uiWidth, // Ograniczenie szerokości modala
                                            decoration:
                                                const BoxDecoration(
                                                    color: Color.fromARGB(
                                                        255,
                                                        240,
                                                        240,
                                                        240),
                                                    borderRadius:
                                                        BorderRadius.only(
                                                      topLeft:
                                                          Radius.circular(
                                                              30),
                                                      topRight:
                                                          Radius.circular(
                                                              30),
                                                    )),
                                            height: uiWidth * 0.8,
                                            child: Container(
                                                margin: EdgeInsets.all(
                                                    uiWidth * 0.1),
                                                child:
                                                    SingleChildScrollView(
                                                  child: Text(hintText),
                                                ))));
                                  },
                                  icon: const Icon(
                                    Icons.lightbulb,
                                    color: Color.fromARGB(238, 255, 199, 44),
                                  ))),
                        ],
                      ),
                      // Dodatkowy odstęp na dole, aby można było przewinąć
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
