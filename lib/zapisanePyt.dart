import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/shared/widgets/answer_buttons.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

class ZapisanePyt extends StatefulWidget {
  const ZapisanePyt({super.key});

  @override
  State<ZapisanePyt> createState() => _ZapisanePytState();
}

class _ZapisanePytState extends State<ZapisanePyt> {
  bool isYesNot = true;
  bool zmiana = false;
  int odpowiedz = 0;
  bool _hasMadeMistake = false;
  List<String> dane = List.filled(10, "");

  bool isFavorite = false;

  List<int> savedIndices = [];
  int currentSavedIndexPosition = 0;
  bool _isLoadingIndices = true;

  String get _currentLangCode => switch (T.aktualnyJezyk) {
        1 => 'en',
        2 => 'de',
        3 => 'uk',
        _ => 'pl',
      };

  void _notifyProgressChanged() {
    try {
      ProviderScope.containerOf(context, listen: false)
          .read(progressRevisionProvider.notifier)
          .bump();
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _loadSavedDataAndIndices();
  }

  Future<void> _loadSavedDataAndIndices() async {
    try {
      await Future.wait([
        QuestionRepository.instance.ensureInitialized(),
        ProgressRepository.instance.ensureInitialized(),
      ]);

      savedIndices = ProgressRepository.instance.getFavoriteQuestionIds();

      if (savedIndices.isNotEmpty) {
        await _loadQuestionData(savedIndices[currentSavedIndexPosition]);
      }
    } catch (e) {
      debugPrint("Błąd podczas ładowania zapisanych indeksów: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingIndices = false;
        });
      }
    }
  }

  Future<void> _loadQuestionData(int questionIndex) async {
    final QuestionModel? question =
        QuestionRepository.instance.getQuestionById(questionIndex);
    if (question != null) {
      final String langCode = _currentLangCode;
      final List<String> localizedAnswers = question.getAnswers(langCode);
      dane = <String>[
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
    } else {
      dane = List.filled(10, '');
    }

    odpowiedz = 0;
    zmiana = false;
    _hasMadeMistake = false;
    final String licenseCode = ProgressRepository.instance.selectedLicenseCode;
    isFavorite = ProgressRepository.instance.isQuestionFavorite(
          questionIndex,
          licenseCode: licenseCode,
        ) ||
        savedIndices.contains(questionIndex);

    if (mounted && !_isLoadingIndices) {
      setState(() {});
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

  Future<void> _removeCurrentAndGoNext() async {
    int removedIndex = savedIndices[currentSavedIndexPosition];
    print("Usuwanie pytania $removedIndex z widoku zapisanych.");

    if (mounted) {
      setState(() {
        savedIndices.removeAt(currentSavedIndexPosition);
      });
    }

    if (savedIndices.isEmpty) {
      print("Brak więcej zapisanych pytań.");
      if (mounted) {
        setState(() {});
      }
      return;
    }

    if (currentSavedIndexPosition >= savedIndices.length) {
      currentSavedIndexPosition = savedIndices.length - 1;
    }

    print("Ładowanie następnego/poprzedniego pytania po usunięciu.");
    await _loadQuestionData(savedIndices[currentSavedIndexPosition]);
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingIndices) {
      return const Scaffold(
        backgroundColor: Color.fromRGBO(240, 240, 240, 1),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (savedIndices.isEmpty) {
      return Scaffold(
        backgroundColor: const Color.fromRGBO(240, 240, 240, 1),
        appBar: AppBar(
          backgroundColor: const Color.fromRGBO(240, 240, 240, 1),
          leading: IconButton(
            icon: Container(
                margin: const EdgeInsets.only(left: 8),
                child: const Icon(Icons.arrow_back_ios)),
            onPressed: () {
              if (GoRouter.maybeOf(context)?.canPop() ?? false) {
                context.pop();
              } else {
                GoRouter.maybeOf(context)?.go('/learn');
              }
            },
          ),
        ),
        body: Center(
            child: Text(T.t("Brak zapisanych pytań."))), // <--- TŁUMACZENIE
      );
    }

    String odpowiedz1 = dane[4];
    String odpowiedz2 = dane[5];
    String odpowiedz3 = dane[6];
    double rawWidth = MediaQuery.of(context).size.width;
    double uiWidth = rawWidth > 600 ? 600 : rawWidth;
    double width = uiWidth;
    double height = MediaQuery.of(context).size.height;
    final colors = context.appColors;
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
            child: const Icon(Icons.arrow_back_ios),
          ),
          onPressed: () {
            if (GoRouter.maybeOf(context)?.canPop() ?? false) {
              context.pop();
            } else {
              GoRouter.maybeOf(context)?.go('/learn');
            }
          },
        ),
        actions: [
          Container(
            margin: EdgeInsets.only(right: width * 0.05),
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
                final int? questionId = int.tryParse(nrPytania);
                if (questionId != null) {
                  final newFavoriteState = !isFavorite;
                  if (newFavoriteState) {
                    HapticService.mediumImpact();
                  } else {
                    HapticService.lightImpact();
                  }
                  setState(() {
                    isFavorite = newFavoriteState;
                    zmiana = true;
                  });

                  await ProgressRepository.instance.setFavorite(
                    licenseCode: ProgressRepository.instance.selectedLicenseCode,
                    questionId: questionId,
                    isFavorite: newFavoriteState,
                    explanationHint: dane[8],
                    updateAllLicensesOnRemove: !newFavoriteState,
                  );
                  _notifyProgressChanged();

                  if (!isFavorite) {
                    await _removeCurrentAndGoNext();
                  }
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
        toolbarHeight: height * 0.05,
      ),
      backgroundColor: colors.background,
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: SingleChildScrollView(
            child: Column(
              children: [
                SizedBox(
                  height: height * 0.01,
                ),
                ExamMediaViewer(
                  mediaFileName: dane[2],
                  mediaType: dane[3] == 'film'
                      ? MediaType.video
                      : (dane[2].isEmpty ? MediaType.none : MediaType.image),
                  margin: EdgeInsets.symmetric(
                    horizontal: width * 0.04,
                    vertical: width * 0.015,
                  ),
                ),
                Container(
                  margin: EdgeInsets.all(width * 0.05),
                  child: Text(
                    pytanie,
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyLarge.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                SizedBox(
                  height: height * 0.015,
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: width * 0.04),
                  child: isYesNot
                      ? YesNoAnswerBar(
                          selectedValue: odpowiedz == 0 ? null : odpowiedz,
                          correctAnswer: odpowiedzString,
                          mode: AnswerMode.study,
                          onSelected: (value) {
                            final bool isCorrect =
                                _isSelectionCorrect(value, odpowiedzString, true);
                            setState(() {
                              if (odpowiedz == 0 && !isCorrect) {
                                _hasMadeMistake = true;
                              }
                              odpowiedz = value;
                            });
                          },
                        )
                      : AbcAnswerList(
                          options: [odpowiedz1, odpowiedz2, odpowiedz3],
                          selectedValue: odpowiedz == 0 ? null : odpowiedz,
                          correctAnswer: odpowiedzString,
                          mode: AnswerMode.study,
                          onSelected: (value) {
                            final bool isCorrect =
                                _isSelectionCorrect(value, odpowiedzString, false);
                            setState(() {
                              if (odpowiedz == 0 && !isCorrect) {
                                _hasMadeMistake = true;
                              }
                              odpowiedz = value;
                            });
                          },
                        ),
                ),
                SizedBox(
                  height: isYesNot ? height * 0.08 : height * 0.02,
                ),
          Container(
            height: width * 0.2,
            width: width * 0.2,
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
                if (odpowiedz == 0) return;

                final int? questionId = int.tryParse(nrPytania);
                if (questionId != null) {
                  final bool isCorrect = !_hasMadeMistake &&
                      _isSelectionCorrect(odpowiedz, odpowiedzString, isYesNot);
                  await ProgressRepository.instance.recordQuestionAnswer(
                    licenseCode: ProgressRepository.instance.selectedLicenseCode,
                    questionId: questionId,
                    isCorrect: isCorrect,
                  );
                  _notifyProgressChanged();
                }

                if (!context.mounted) return;
                if (currentSavedIndexPosition < savedIndices.length - 1) {
                  currentSavedIndexPosition++;
                  await _loadQuestionData(
                      savedIndices[currentSavedIndexPosition]);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(T.t(
                            "To ostatnie zapisane pytanie."))), // <--- TŁUMACZENIE
                  );
                }
              },
              icon: const Icon(Icons.arrow_forward),
              color: odpowiedz == 0
                  ? const Color.fromARGB(100, 30, 29, 29)
                  : const Color.fromARGB(190, 30, 29, 29),
              iconSize: width * 0.08,
            ),
          ),
          SizedBox(
            height: height * 0.0075,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                margin:
                    EdgeInsets.only(top: width * 0.015, left: width * 0.055),
                child: Text(
                  "${T.t('Pytanie:')}\n#$nrPytania", // <--- TŁUMACZENIE
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    fontFamily: "Inter",
                    fontWeight: FontWeight.w200,
                    color: const Color.fromARGB(150, 30, 30, 30),
                    fontSize: width * 0.025,
                  ),
                ),
              ),
              Container(
                  margin:
                      EdgeInsets.only(top: width * 0.015, right: width * 0.055),
                  child: IconButton(
                      style: ButtonStyle(
                        overlayColor: WidgetStateProperty.all<Color?>(
                            const Color.fromARGB(100, 255, 208, 0)),
                        backgroundColor: WidgetStateProperty.all<Color>(
                            const Color.fromARGB(75, 255, 213, 98)),
                        shape: WidgetStateProperty.all<RoundedRectangleBorder>(
                          RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(50.0),
                          ),
                        ),
                      ),
                      onPressed: () {
                        // Tymczasowy fallback zwracający tekst z dane[8] po usunięciu paczki translator
                        final String hintText = dane.length > 8 ? dane[8] : '';

                        showModalBottomSheet(
                            backgroundColor: Colors.transparent,
                            isScrollControlled: true,
                            context: context,
                            builder: (ctx) => Container(
                                decoration: const BoxDecoration(
                                    color: Color.fromARGB(255, 240, 240, 240),
                                    borderRadius: BorderRadius.only(
                                      topLeft: Radius.circular(30),
                                      topRight: Radius.circular(30),
                                    )),
                                height: width * 0.8,
                                child: Container(
                                    margin: EdgeInsets.all(width * 0.1),
                                    child: SingleChildScrollView(
                                      child: Text(hintText),
                                    ))));
                      },
                      icon: const Icon(
                        Icons.lightbulb,
                        color: Color.fromARGB(238, 255, 199, 44),
                      ))),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
          ),
        ),
      ),
    );
  }
}