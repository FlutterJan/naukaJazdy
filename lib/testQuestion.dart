import 'dart:async';
import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/data/models/question_model.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/shared/widgets/answer_buttons.dart';
import 'package:nauka_jazdy/shared/widgets/exam_media_viewer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nauka_jazdy/tlumaczenia.dart'; // <--- IMPORT

//
// TestResultsScreen
//
class TestResultsScreen extends StatelessWidget {
  final int score;
  final int totalQuestions;
  final List<Map<String, dynamic>> results;

  static const String appFontFamily = "Inter";
  static const Color primaryTextColor = Color.fromARGB(230, 30, 30, 30);

  const TestResultsScreen({
    Key? key,
    required this.score,
    required this.totalQuestions,
    required this.results,
  }) : super(key: key);

  void _showQuestionDetailsDialog(
      BuildContext context, Map<String, dynamic> result) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        // Obliczenie szerokości dla dialogu na tablecie
        double width = MediaQuery.of(context).size.width;
        // Ograniczamy szerokość dialogu na tablecie
        double dialogWidth = width > 600 ? 500 : width * 0.9;

        return AlertDialog(
          title: Text(
              "${T.t('Pytanie')} (ID: #${result['questionId']})"), // <--- TŁUMACZENIE
          content: SizedBox(
            width: dialogWidth,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _MediaViewer(
                    mediaFile: result['mediaFile'],
                    mediaType: result['mediaType'],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    result['questionText'],
                    style: const TextStyle(
                      fontFamily: appFontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Divider(height: 24, thickness: 1),
                  Text(
                    T.t("Poprawna odpowiedź:"), // <--- TŁUMACZENIE
                    style: TextStyle(
                      fontFamily: appFontFamily,
                      fontSize: 14,
                      color: primaryTextColor.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green[50],
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Text(
                      result['correctAnswer'], // Odpowiedź A/B/C lub Tak/Nie
                      style: TextStyle(
                        fontFamily: appFontFamily,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.green[800],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(T.t("Zamknij")), // <--- TŁUMACZENIE
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // --- SKALOWANIE UI DLA TABLETU ---
    double rawWidth = MediaQuery.of(context).size.width;
    // Ograniczamy szerokość treści do 600px na tabletach
    double uiWidth = rawWidth > 600 ? 600 : rawWidth;

    const int maxPoints = 74;
    const int passingScore = 68;
    bool passed = score >= passingScore;

    final Color resultColor = passed
        ? const Color.fromARGB(255, 23, 145, 28)
        : const Color.fromARGB(255, 201, 31, 31);
    final Color appBarColor = passed
        ? const Color.fromARGB(150, 56, 142, 60)
        : const Color.fromARGB(150, 211, 47, 47);
    final IconData resultIcon =
        passed ? Icons.check_circle_outline : Icons.highlight_off_outlined;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          T.t("Wynik Egzaminu"), // <--- TŁUMACZENIE
          style: const TextStyle(
            fontFamily: appFontFamily,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: appBarColor,
        automaticallyImplyLeading: false,
        elevation: 3,
      ),
      backgroundColor: const Color.fromRGBO(240, 240, 240, 1),
      // Centrujemy i ograniczamy szerokość całej strony
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Icon(
                          resultIcon,
                          color: resultColor,
                          size: 100,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          passed
                              ? T.t("EGZAMIN ZDANY")
                              : T.t("EGZAMIN NIEDANY"), // <--- TŁUMACZENIE
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: appFontFamily,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: resultColor,
                          ),
                        ),
                        const SizedBox(height: 30),
                        Text(
                          T.t("Twój wynik:"), // <--- TŁUMACZENIE
                          style: const TextStyle(
                            fontFamily: appFontFamily,
                            fontSize: 20,
                            color: primaryTextColor,
                          ),
                        ),
                        Text(
                          "$score / $maxPoints",
                          style: const TextStyle(
                            fontFamily: appFontFamily,
                            fontSize: 60,
                            fontWeight: FontWeight.bold,
                            color: primaryTextColor,
                          ),
                        ),
                        Text(
                          passed
                              ? "Gratulacje! (min. $passingScore pkt)"
                              : "Niestety, minimalny próg to $passingScore pkt.",
                          style: TextStyle(
                            fontFamily: appFontFamily,
                            fontSize: 16,
                            fontStyle: FontStyle.italic,
                            color: primaryTextColor.withOpacity(0.7),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "${T.t('Odpowiedziano na')} $totalQuestions ${T.t('pytań')}",
                          style: TextStyle(
                            fontFamily: appFontFamily,
                            fontSize: 14,
                            color: primaryTextColor.withOpacity(0.7),
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Divider(thickness: 1),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                          child: Text(
                            T.t("Podsumowanie pytań (dotknij, by zobaczyć)"), // <--- TŁUMACZENIE
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: appFontFamily,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: primaryTextColor,
                            ),
                          ),
                        ),
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: results.length,
                          itemBuilder: (context, index) {
                            final result = results[index];
                            final bool isCorrect = result['isCorrect'];
                            final String userAnswer = result['userAnswer'];
                            final String correctAnswer =
                                result['correctAnswer'];

                            return Card(
                              color:
                                  isCorrect ? Colors.green[50] : Colors.red[50],
                              margin: const EdgeInsets.symmetric(vertical: 5),
                              elevation: 1,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: BorderSide(
                                  color: isCorrect
                                      ? Colors.green.shade200
                                      : Colors.red.shade200,
                                  width: 0.5,
                                ),
                              ),
                              child: ListTile(
                                onTap: () {
                                  _showQuestionDetailsDialog(context, result);
                                },
                                leading: Icon(
                                  isCorrect ? Icons.check_circle : Icons.cancel,
                                  color: isCorrect
                                      ? Colors.green[700]
                                      : Colors.red[700],
                                ),
                                title: Text(
                                  "${T.t('Pytanie')} ${index + 1} (ID: #${result['questionId']})", // <--- TŁUMACZENIE
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontFamily: appFontFamily,
                                    color: primaryTextColor.withOpacity(0.9),
                                  ),
                                ),
                                subtitle: isCorrect
                                    ? Text(
                                        "${T.t('Poprawna odpowiedź')} $correctAnswer. ${T.t('Zdobyto:')} ${result['points']} ${T.t('pkt.')}",
                                        style: const TextStyle(
                                          fontFamily: appFontFamily,
                                        ),
                                      )
                                    : Text(
                                        "${T.t('Twoja odp:')} $userAnswer\n${T.t('Poprawna:')} $correctAnswer\n${T.t('Stracono:')} ${result['pointsPossible']} ${T.t('pkt.')}",
                                        style: const TextStyle(
                                          fontFamily: appFontFamily,
                                          height: 1.4,
                                        ),
                                      ),
                                isThreeLine: !isCorrect,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: primaryTextColor,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 40, vertical: 15),
                    elevation: 3,
                    shadowColor: Colors.black.withOpacity(0.2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50.0),
                    ),
                  ),
                  onPressed: () {
                    if (GoRouter.maybeOf(context)?.canPop() ?? false) {
                      context.pop();
                    } else {
                      GoRouter.maybeOf(context)?.go('/exam');
                    }
                  },
                  child: Text(
                    T.t("Powrót do menu"), // <--- TŁUMACZENIE
                    style: const TextStyle(
                      fontFamily: appFontFamily,
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}

//
// _MediaViewer (bez zmian)
//
class _MediaViewer extends StatelessWidget {
  final String mediaFile;
  final String mediaType;

  const _MediaViewer({required this.mediaFile, required this.mediaType});

  @override
  Widget build(BuildContext context) {
    return ExamMediaViewer(
      mediaFileName: mediaFile,
      mediaType: mediaType == 'film'
          ? MediaType.video
          : (mediaFile.isEmpty ? MediaType.none : MediaType.image),
    );
  }
}

//
// Widget TestQuestion
//
class TestQuestion extends StatefulWidget {
  final int kategoriaPrawaJazdy;
  final List<int> index;
  final int akutlanyIndexPyt;
  final int indexTestu;
  final int currentScore;
  final List<Map<String, dynamic>> resultsList;

  const TestQuestion({
    super.key,
    required this.kategoriaPrawaJazdy,
    required this.index,
    required this.akutlanyIndexPyt,
    required this.indexTestu,
    required this.currentScore,
    this.resultsList = const [],
  });

  @override
  State<TestQuestion> createState() => _TestQuestionState();
}

class _TestQuestionState extends State<TestQuestion> {
  Timer? _timer;
  int _countdown = 0;

  bool isYesNot = true;
  int odpowiedz = 0;
  List<String> dane = List.filled(11, "");
  bool _isLoading = true;

  Future<List<String>> processCsvDataAsync(int rowIndex) async {
    int przesuniecie = T.aktualnyJezyk;
    int x = przesuniecie > 0 ? przesuniecie * 4 + 7 : 0;
    String assetPath = "assets/DANE1.csv";
    List<String> loadedDane = List.filled(11, "");

    try {
      final String input = await rootBundle.loadString(assetPath);

      final List<List<dynamic>> rows =
          const CsvToListConverter(fieldDelimiter: ';').convert(input);

      if (rowIndex < rows.length) {
        final row = rows[rowIndex];
        final values = row.map((cell) => cell.toString()).toList();

        if (values.length > 27) {
          loadedDane[0] = values[2 + x];
          loadedDane[1] = values[6];
          loadedDane[2] = values[7].replaceAll('.wmv', '');
          loadedDane[3] = values[7].contains(".wmv") ? "film" : "zdjecie";
          loadedDane[4] = values[3 + x];
          loadedDane[5] = values[4 + x];
          loadedDane[6] = values[5 + x];
          loadedDane[7] = values[1];
          loadedDane[8] = values[27];
          loadedDane[9] = values[0];
          loadedDane[10] = values[25];
        } else {
          print("Błąd: Wiersz $rowIndex ma za mało kolumn (${values.length})");
        }
      } else {
        print(
            'Błąd: Indeks $rowIndex jest poza zakresem. Plik ma ${rows.length} wierszy.');
      }
    } catch (e) {
      print('Wystąpił błąd podczas odczytu pliku CSV z assets: $e');
    }

    return loadedDane;
  }

  @override
  void initState() {
    super.initState();
    _loadQuestionData();
  }

  Future<void> _loadQuestionData() async {
    if (widget.index.isEmpty ||
        widget.akutlanyIndexPyt < 0 ||
        widget.akutlanyIndexPyt >= widget.index.length) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      return;
    }

    final loadedDane =
        await processCsvDataAsync(widget.index[widget.akutlanyIndexPyt]);

    if (!mounted) return;

    setState(() {
      dane = loadedDane;

      if (dane[1].contains("Tak") || dane[1].contains("Nie")) {
        isYesNot = true;
        _countdown = 20;
      } else {
        isYesNot = false;
        _countdown = 50;
      }
      if (dane[3] != 'film' || dane[2].isEmpty) {
        startTimer();
      }

      _isLoading = false;
    });
  }

  void startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown > 0) {
        if (mounted) {
          setState(() {
            _countdown--;
          });
        }
      } else {
        print("CZAS UPŁYNĄŁ!");
        HapticService.vibrate();
        _calculateAndGoNext();
      }
    });
  }

  Future<void> _saveTestResult(int score, int maxPoints) async {
    final prefs = await SharedPreferences.getInstance();
    String key =
        'test_result_kat_${widget.kategoriaPrawaJazdy}_index_${widget.indexTestu}';
    Map<String, dynamic> testData = {
      'score': score,
      'maxPoints': maxPoints,
    };
    String jsonData = jsonEncode(testData);
    await prefs.setString(key, jsonData);
    await prefs.setInt(
      'last_test_score_kat_${widget.kategoriaPrawaJazdy}',
      score,
    );
    if (mounted) {
      try {
        ProviderScope.containerOf(context, listen: false)
            .read(progressRevisionProvider.notifier)
            .bump();
      } catch (_) {}
    }
  }

  Future<void> _calculateAndGoNext() async {
    _timer?.cancel();

    bool isCorrect = false;
    int points = int.tryParse(dane[10]) ?? 0;
    String correctAnswer = dane[1];

    if (isYesNot) {
      if ((correctAnswer.contains("Tak") && odpowiedz == 2) ||
          (correctAnswer.contains("Nie") && odpowiedz == 1)) {
        isCorrect = true;
      }
    } else {
      if ((correctAnswer == "A" && odpowiedz == 1) ||
          (correctAnswer == "B" && odpowiedz == 2) ||
          (correctAnswer == "C" && odpowiedz == 3)) {
        isCorrect = true;
      }
    }

    int pointsEarned = (odpowiedz == 0) ? 0 : (isCorrect ? points : 0);
    int newScore = widget.currentScore + pointsEarned;

    String userAnswerString;
    if (odpowiedz == 0) {
      userAnswerString = T.t("Brak"); // <--- TŁUMACZENIE
    } else if (isYesNot) {
      userAnswerString =
          (odpowiedz == 1) ? T.t("Nie") : T.t("Tak"); // <--- TŁUMACZENIE
    } else {
      userAnswerString = (odpowiedz == 1)
          ? "A"
          : (odpowiedz == 2)
              ? "B"
              : "C";
    }

    final Map<String, dynamic> resultData = {
      'questionText': dane[0],
      'userAnswer': userAnswerString,
      'correctAnswer': correctAnswer,
      'isCorrect': isCorrect,
      'points': pointsEarned,
      'pointsPossible': points,
      'questionId': dane[7],
      'mediaFile': dane[2],
      'mediaType': dane[3],
    };

    final List<Map<String, dynamic>> newResultsList =
        List.from(widget.resultsList)..add(resultData);

    if (widget.akutlanyIndexPyt >= widget.index.length - 1) {
      const int maxPointsInTest = 74;
      await _saveTestResult(newScore, maxPointsInTest);

      if (mounted) {
        context.pushReplacement(
          '/exam/results',
          extra: TestResultsRouteArgs(
            score: newScore,
            totalQuestions: widget.index.length,
            results: newResultsList,
          ),
        );
      }
    } else {
      if (mounted) {
        context.pushReplacement(
          '/exam/simulation/${widget.indexTestu}?q=${widget.akutlanyIndexPyt + 1}',
          extra: TestSimulationRouteArgs(
            kategoriaPrawaJazdy: widget.kategoriaPrawaJazdy,
            index: widget.index,
            currentPos: widget.akutlanyIndexPyt + 1,
            currentScore: newScore,
            resultsList: newResultsList,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(T.t("Ładowanie pytania...")), // <--- TŁUMACZENIE
          backgroundColor: const Color.fromRGBO(240, 240, 240, 1),
          automaticallyImplyLeading: false,
        ),
        backgroundColor: const Color.fromRGBO(240, 240, 240, 1),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // --- LOGIKA SKALOWANIA TABLETU ---
    double rawWidth = MediaQuery.of(context).size.width;
    double rawHeight = MediaQuery.of(context).size.height;
    // Ogranicznik szerokości dla treści
    double uiWidth = rawWidth > 600 ? 600 : rawWidth;

    String pytanie = dane[0];
    String odpowiedz1 = dane[4];
    String odpowiedz2 = dane[5];
    String odpowiedz3 = dane[6];
    String nrPytania = dane[7];
    int pkt = int.tryParse(dane[10]) ?? 0;
    final colors = context.appColors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        toolbarHeight: 60,
        automaticallyImplyLeading: false,
        backgroundColor: colors.background,
        leading: Container(
          width: 500, // Zostawiamy oryginalną szerokość w AppBarze
          alignment: Alignment.center,
          child: Text(
            "${pkt}pkt",
            style: AppTypography.titleMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
        ),
        title: Center(
          child: Text(
            "${T.t('Czas:')} $_countdown s", // <--- TŁUMACZENIE
            style: AppTypography.headlineSmall.copyWith(
              color: _countdown <= 10 ? colors.error : colors.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        actions: [
          IconButton(
              onPressed: () {
                showAlertDialog(context);
              },
              icon: const Icon(
                Icons.cancel,
                color: Color.fromARGB(100, 244, 67, 54),
              ))
        ],
      ),
      // Centrujemy body i używamy uiWidth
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
                      : (dane[2].isEmpty ? MediaType.none : MediaType.image),
                  onVideoInitialized: () {
                    if (_timer == null && mounted) {
                      startTimer();
                    }
                  },
                  margin: EdgeInsets.symmetric(
                    horizontal: uiWidth * 0.04,
                    vertical: uiWidth * 0.015,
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
                  padding: EdgeInsets.symmetric(horizontal: uiWidth * 0.04),
                  child: isYesNot
                      ? YesNoAnswerBar(
                          selectedValue: odpowiedz == 0 ? null : odpowiedz,
                          mode: AnswerMode.exam,
                          onSelected: (value) {
                            setState(() {
                              odpowiedz = value;
                            });
                          },
                        )
                      : AbcAnswerList(
                          options: [odpowiedz1, odpowiedz2, odpowiedz3],
                          selectedValue: odpowiedz == 0 ? null : odpowiedz,
                          mode: AnswerMode.exam,
                          onSelected: (value) {
                            setState(() {
                              odpowiedz = value;
                            });
                          },
                        ),
                ),
                SizedBox(height: isYesNot ? rawHeight * 0.08 : rawHeight * 0.02),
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
                    onPressed: () {
                      if (odpowiedz != 0) {
                        _calculateAndGoNext();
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
                Container(
                  margin: EdgeInsets.only(
                      top: uiWidth * 0.015, left: uiWidth * 0.055),
                  child: Text(
                    "${T.t('Pytanie')} ${widget.akutlanyIndexPyt + 1} / ${widget.index.length}\n(ID: #$nrPytania)", // <--- TŁUMACZENIE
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
                // Dodatkowy padding na dole, żeby można było przewijać
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

//
// showAlertDialog
//
showAlertDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (BuildContext dialogContext) {
      final Widget okButton = TextButton(
        style: const ButtonStyle(
          backgroundColor:
              WidgetStatePropertyAll(Color.fromARGB(55, 244, 67, 54)),
        ),
        child: Text(
          T.t("Wyjdź"), // <--- TŁUMACZENIE
          style: const TextStyle(
            fontWeight: FontWeight.w400,
            fontSize: 14,
            color: Color.fromARGB(180, 0, 0, 0),
          ),
        ),
        onPressed: () {
          Navigator.of(dialogContext).pop();
          if (!context.mounted) return;
          if (GoRouter.maybeOf(context)?.canPop() ?? false) {
            context.pop();
          } else {
            GoRouter.maybeOf(context)?.go('/exam');
          }
        },
      );

      final Widget cancelButton = TextButton(
        style: const ButtonStyle(
          backgroundColor:
              WidgetStatePropertyAll(Color.fromARGB(40, 244, 67, 54)),
        ),
        child: Text(
          T.t("Anuluj"), // <--- TŁUMACZENIE
          style: const TextStyle(
            fontWeight: FontWeight.w400,
            fontSize: 14,
            color: Color.fromARGB(180, 0, 0, 0),
          ),
        ),
        onPressed: () {
          Navigator.of(dialogContext).pop();
        },
      );

      return AlertDialog(
        title: Text(
          T.t("Zakończ"), // <--- TŁUMACZENIE
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 24,
            color: Colors.black87,
          ),
        ),
        content: Text(
          T.t("Czy napewno chcesz zakończyć test?"), // <--- TŁUMACZENIE
          style: const TextStyle(
            fontWeight: FontWeight.w400,
            fontSize: 18,
            color: Color.fromARGB(200, 0, 0, 0),
          ),
        ),
        actions: [
          cancelButton,
          okButton,
        ],
      );
    },
  );
}