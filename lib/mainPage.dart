import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/data/repositories/question_repository.dart';
import 'package:nauka_jazdy/progresBar.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:nauka_jazdy/listyTestow.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

class _MainMenuItem extends StatelessWidget {
  final Widget child;
  final double width;
  final String? routePath;
  final bool useGo;
  final bool isSettings;
  final void Function()? arrowForward;
  final void Function()? arrowBack;
  final VoidCallback? onReturn;

  const _MainMenuItem({
    required this.child,
    required this.width,
    this.routePath,
    this.useGo = false,
    this.isSettings = false,
    this.arrowForward,
    this.arrowBack,
    this.onReturn,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(30.0),
      onTap: (isSettings || routePath == null)
          ? arrowForward
          : () async {
              if (useGo) {
                context.go(routePath!);
              } else {
                await context.push(routePath!);
                onReturn?.call();
              }
            },
      child: Container(
        width: width * 0.4,
        height: width * 0.4,
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 5,
              offset: const Offset(0, 3),
            ),
          ],
          color: Colors.white,
          borderRadius: BorderRadius.circular(30.0),
        ),
        child: Stack(children: [
          Center(child: child),
          if (isSettings)
            Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                      onPressed: arrowBack,
                      icon: const Icon(
                        Icons.arrow_back,
                        color: Color.fromARGB(120, 30, 29, 29),
                      )),
                  SizedBox(
                    width: width * 0.15,
                  ),
                  IconButton(
                      onPressed: arrowForward,
                      icon: const Icon(Icons.arrow_forward,
                          color: Color.fromARGB(120, 30, 29, 29)))
                ],
              ),
            )
        ]),
      ),
    );
  }
}

class _MainMenuItemRow extends StatelessWidget {
  final bool leftPrimary;
  final Widget leftChild;
  final Widget rightChild;
  final String? leftRoute;
  final bool leftUseGo;
  final String? rightRoute;
  final bool rightUseGo;
  final double width; // To teraz będzie nasze uiWidth
  final bool isRightClickable;
  final bool isLeftSettings;
  final void Function()? arrowForward;
  final void Function()? arrowBack;
  final VoidCallback? onReturn;

  const _MainMenuItemRow({
    required this.leftPrimary,
    required this.leftChild,
    required this.rightChild,
    this.leftRoute,
    this.leftUseGo = false,
    this.rightRoute,
    this.rightUseGo = false,
    required this.width,
    this.isRightClickable = true,
    this.isLeftSettings = false,
    this.arrowForward,
    this.arrowBack,
    this.onReturn,
  });

  @override
  Widget build(BuildContext context) {
    final Widget rightWidget = leftPrimary && isRightClickable
        ? _MainMenuItem(
            child: rightChild,
            width: width,
            routePath: rightRoute,
            useGo: rightUseGo,
            onReturn: onReturn,
          )
        : SizedBox(
            height: width * 0.4,
            width: width * 0.4,
            child: rightChild,
          );

    final leftWidget = _MainMenuItem(
      child: leftChild,
      width: width,
      routePath: leftRoute,
      useGo: leftUseGo,
      isSettings: isLeftSettings,
      arrowForward: arrowForward,
      arrowBack: arrowBack,
      onReturn: onReturn,
    );

    return SizedBox(
      width: width,
      child: Row(
        children: [
          SizedBox(width: width * 0.05),
          leftPrimary ? leftWidget : rightWidget,
          SizedBox(width: width * 0.1),
          leftPrimary ? rightWidget : leftWidget,
          SizedBox(width: width * 0.05),
        ],
      ),
    );
  }
}

class MainPage extends ConsumerStatefulWidget {
  const MainPage({super.key});

  @override
  ConsumerState<MainPage> createState() => _MainPageState();
}

class _MainPageState extends ConsumerState<MainPage> {

  final List<String> kategoriePrawaJazdy = [
    'Znaki ostrzegawcze',
    'Znaki zakazu',
    'Znaki nakazu',
    'Znaki informacyjne',
    'Znaki poziome',
    'Sygnalizacja świetlna',
    'Sygnały dawane przez osoby uprawnione',
    'Pierwszeństwo przejazdu',
    'Prędkość i hamowanie',
    'Manewry na drodze (wyprzedzanie, omijanie, zmiana pasa, cofanie, zawracanie)',
    'Zatrzymanie i postój',
    'Zachowanie wobec pieszych i rowerzystów',
    'Włączanie się do ruchu',
    'Używanie świateł i sygnałów dźwiękowych',
    'Ruch na drogach specjalnych (autostrady, ekspresowe, strefy ruchu)',
    'Technika kierowania i obsługa pojazdu',
    'Obowiązki kierowcy i dokumenty',
    'Bezpieczeństwo i wyposażenie pojazdu',
    'Wpływ stanu psychofizycznego na jazdę',
    'Postępowanie w razie wypadku',
    'Pierwsza pomoc',
    'Holowanie i awarie',
  ];

  final List<List<int>> licznoscPytanNaKategorie = [
    [80, 122, 65, 65, 64, 19],
    [67, 94, 60, 57, 55, 19],
    [16, 25, 11, 11, 10, 1],
    [28, 59, 25, 24, 20, 2],
    [118, 132, 106, 107, 105, 9],
    [99, 95, 74, 74, 73, 28],
    [48, 50, 41, 41, 41, 9],
    [219, 252, 183, 183, 179, 43],
    [43, 76, 37, 43, 28, 21],
    [248, 278, 191, 191, 166, 21],
    [66, 91, 51, 50, 51, 0],
    [115, 121, 95, 95, 90, 30],
    [46, 38, 28, 30, 27, 8],
    [79, 118, 74, 76, 63, 20],
    [76, 89, 65, 66, 44, 1],
    [59, 72, 34, 38, 41, 98],
    [81, 89, 71, 98, 42, 18],
    [58, 114, 86, 50, 34, 12],
    [19, 29, 13, 14, 14, 16],
    [41, 47, 38, 40, 35, 25],
    [26, 23, 14, 9, 22, 10],
    [21, 54, 29, 35, 18, 17],
  ];

  @override
  void initState() {
    super.initState();
    ProgressRepository.instance.ensureInitialized();
    QuestionRepository.instance.ensureInitialized();
  }

  Future<List<int>> _loadTestProgress(int kategoriaPrawaJazdyIndex) async {
    final prefs = await SharedPreferences.getInstance();
    List<List<int>> currentTestList;
    switch (kategoriaPrawaJazdyIndex) {
      case 0:
        currentTestList = listy().tabelaA;
        break;
      case 1:
        currentTestList = listy().tabelaB;
        break;
      case 2:
        currentTestList = listy().tabelaC;
        break;
      case 3:
        currentTestList = listy().tabelaD;
        break;
      case 4:
        currentTestList = listy().tabelaT;
        break;
      default:
        currentTestList = listy().tabelaB;
    }
    int totalCount = currentTestList.length;
    int completedCount = 0;
    for (int i = 0; i < totalCount; i++) {
      String key = 'test_result_kat_${kategoriaPrawaJazdyIndex}_index_$i';
      String? jsonData = prefs.getString(key);
      if (jsonData != null) {
        try {
          Map<String, dynamic> testData = jsonDecode(jsonData);
          int score = testData['score'] ?? 0;
          if (score > 0) {
            completedCount++;
          }
        } catch (e) {
          // Błąd
        }
      }
    }
    return [completedCount, totalCount];
  }

  Future<List<int>> _loadNaukaProgress(LicenseCategory licenseCategory) async {
    await Future.wait([
      QuestionRepository.instance.ensureInitialized(),
      ProgressRepository.instance.ensureInitialized(),
    ]);

    final String licenseCode = licenseCategory.code;
    int totalSum = 0;
    int completedSum = 0;

    for (int i = 0; i < kategoriePrawaJazdy.length; i++) {
      final questions = QuestionRepository.instance
          .getQuestionsForThematicCategory(i, licenseCode);
      totalSum += questions.length;
      completedSum += ProgressRepository.instance.getAnsweredCountForQuestions(
        licenseCode,
        questions.map((q) => q.id),
      );
    }

    return [completedSum, totalSum];
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsState settings = ref.watch(appSettingsProvider);
    ref.watch(progressRevisionProvider);
    T.syncFromLanguage(settings.language);
    final int currentLicenseIndex = settings.licenseCategory.legacyIndex;
    // --- OBLICZENIA DLA TABLETU ---
    double rawWidth = MediaQuery.of(context).size.width;
    double rawHeight = MediaQuery.of(context).size.height;

    // Jeżeli ekran jest szerszy niż 550px (tablet), ustawiamy sztywne 500px jako szerokość UI.
    // Dzięki temu przyciski będą wyglądać jak na dużym telefonie pośrodku ekranu tabletu.
    double uiWidth = rawWidth > 550 ? 500 : rawWidth;
    // -----------------------------

    // Helper do budowania widgetów postępu (używamy uiWidth zamiast width)
    Widget buildProgressIndicator(Future<List<int>> future) {
      return FutureBuilder<List<int>>(
        future: future,
        builder: (BuildContext context, AsyncSnapshot<List<int>> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: uiWidth * 0.35,
                  height: uiWidth * 0.35,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color.fromARGB(30, 47, 56, 71),
                  ),
                ),
                SizedBox(
                  width: uiWidth * 0.2,
                  height: uiWidth * 0.2,
                  child: const CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color.fromARGB(75, 47, 56, 71),
                  ),
                ),
              ],
            );
          } else if (snapshot.hasError) {
            return Center(child: Text(T.t('Błąd')));
          } else {
            final int completedCount = snapshot.data?[0] ?? 0;
            final int totalCount = snapshot.data?[1] ?? 1;
            final double progress =
                (totalCount == 0) ? 0.0 : completedCount / totalCount;

            return Stack(
              children: [
                Center(
                  child: Container(
                    width: uiWidth * 0.35,
                    height: uiWidth * 0.35,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color.fromARGB(30, 47, 56, 71),
                    ),
                    child: CircularPercentIndicator(
                      animationDuration: 1500,
                      animation: true,
                      radius: uiWidth * 0.35 / 2,
                      lineWidth: 3,
                      percent: progress,
                      backgroundColor: Colors.transparent,
                      progressColor: const Color.fromARGB(75, 47, 56, 71),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.center,
                    child: Text(
                      "$completedCount/$totalCount",
                      style: TextStyle(
                        color: const Color.fromARGB(120, 47, 56, 71),
                        fontSize: uiWidth * 0.05,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
        },
      );
    }

    final progressIndicatorForNauka =
        buildProgressIndicator(_loadNaukaProgress(settings.licenseCategory));
    final progressIndicatorForTesty =
        buildProgressIndicator(_loadTestProgress(currentLicenseIndex));

    return Scaffold(
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        backgroundColor: const Color.fromRGBO(240, 240, 240, 1),
        toolbarHeight: rawHeight * 0.02,
        automaticallyImplyLeading: false,
      ),
      backgroundColor: const Color.fromRGBO(240, 240, 240, 1),
      // --- GLÓWNY STACK CENTRUJĄCY DLA TABLETU ---
      body: Center(
        child: SizedBox(
          width: uiWidth, // Ograniczenie szerokości UI
          child: Stack(
            children: [
              Column(
                children: [
                  FutureBuilder<List<List<int>>>(
                      future: Future.wait([
                        _loadNaukaProgress(settings.licenseCategory),
                        _loadTestProgress(currentLicenseIndex),
                      ]),
                      builder: (BuildContext context,
                          AsyncSnapshot<List<List<int>>> snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const ProgressBar(progress: 0.0);
                        } else if (snapshot.hasError) {
                          return Center(child: Text(T.t('Błąd')));
                        } else {
                          final naukaData = snapshot.data?[0] ?? [0, 1];
                          final testData = snapshot.data?[1] ?? [0, 1];
                          final int completedTotal = naukaData[0] + testData[0];
                          final int total = naukaData[1] + testData[1];
                          final double progress =
                              (total == 0) ? 0.0 : completedTotal / total;
                          return ProgressBar(
                              progress:
                                  double.parse(progress.toStringAsFixed(2)));
                        }
                      }),
                  // Używamy Expanded, aby SingleChildScrollView zajmował resztę miejsca
                  Expanded(
                    child: SingleChildScrollView(
                        child: Column(children: [
                      SizedBox(
                        height: rawHeight * 0.04,
                      ),
                      _MainMenuItemRow(
                        width: uiWidth, // Przekazujemy uiWidth
                        leftPrimary: true,
                        leftRoute: '/learn',
                        leftUseGo: true,
                        isRightClickable: false,
                        onReturn: () => setState(() {}),
                        leftChild: Stack(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: uiWidth * 0.3,
                                      child: ClipRRect(
                                        child: Transform.scale(
                                          scale: 1.5,
                                          child: Image.asset(
                                            "assets/nauka.png",
                                            width: uiWidth * 0.4,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text(
                                      T.t("Nauka"),
                                      style: TextStyle(
                                          color: const Color.fromARGB(
                                              160, 39, 47, 61),
                                          fontSize: uiWidth * 0.045,
                                          letterSpacing: -1,
                                          fontWeight: FontWeight.w500),
                                    ),
                                    SizedBox(
                                      height: uiWidth * 0.05,
                                    )
                                  ],
                                ),
                              ],
                            )
                          ],
                        ),
                        rightChild: progressIndicatorForNauka,
                      ),
                      SizedBox(
                        height: rawHeight * 0.05,
                      ),
                      _MainMenuItemRow(
                        width: uiWidth,
                        leftPrimary: false,
                        leftRoute: '/exam',
                        leftUseGo: true,
                        isRightClickable: false,
                        onReturn: () => setState(() {}),
                        leftChild: Stack(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: uiWidth * 0.3,
                                      child: ClipRRect(
                                        child: Transform.scale(
                                          scale: 1.5,
                                          child: Image.asset(
                                            "assets/testy.png",
                                            width: uiWidth * 0.4,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text(
                                      T.t("Testy"),
                                      style: TextStyle(
                                          color: const Color.fromARGB(
                                              160, 39, 47, 61),
                                          fontSize: uiWidth * 0.045,
                                          letterSpacing: -1,
                                          fontWeight: FontWeight.w500),
                                    ),
                                    SizedBox(
                                      height: uiWidth * 0.05,
                                    )
                                  ],
                                ),
                              ],
                            )
                          ],
                        ),
                        rightChild: progressIndicatorForTesty,
                      ),
                      SizedBox(
                        height: rawHeight * 0.05,
                      ),
                      _MainMenuItemRow(
                        width: uiWidth,
                        leftPrimary: true,
                        leftRoute: '/learn/saved',
                        rightRoute: '/knowledge',
                        rightUseGo: true,
                        isRightClickable: true,
                        onReturn: () => setState(() {}),
                        leftChild: Stack(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: uiWidth * 0.3,
                                      child: ClipRRect(
                                        child: Transform.scale(
                                          scale: 1.5,
                                          child: Image.asset(
                                            "assets/zapisanePyt.png",
                                            width: uiWidth * 0.4,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Container(
                                      constraints: BoxConstraints(
                                          maxWidth: uiWidth * 0.35),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          T.t("Zapisane pytania"),
                                          style: TextStyle(
                                              color: const Color.fromARGB(
                                                  160, 39, 47, 61),
                                              fontSize: uiWidth * 0.045,
                                              letterSpacing: -1,
                                              fontWeight: FontWeight.w500),
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      height: uiWidth * 0.05,
                                    )
                                  ],
                                ),
                              ],
                            )
                          ],
                        ),
                        rightChild: Container(
                          width: uiWidth * 0.4,
                          height: uiWidth * 0.4,
                          decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                spreadRadius: 1,
                                blurRadius: 5,
                                offset: const Offset(0, 3),
                              ),
                            ],
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30.0),
                          ),
                          child: Stack(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    mainAxisAlignment: MainAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        width: uiWidth * 0.3,
                                        child: ClipRRect(
                                          child: Transform.scale(
                                            scale: 1.5,
                                            child: Image.asset(
                                              "assets/znaki.png",
                                              width: uiWidth * 0.4,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Container(
                                        constraints: BoxConstraints(
                                            maxWidth: uiWidth * 0.35),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            T.t("Znaki drogowe"),
                                            style: TextStyle(
                                                color: const Color.fromARGB(
                                                    160, 39, 47, 61),
                                                fontSize: uiWidth * 0.045,
                                                letterSpacing: -1,
                                                fontWeight: FontWeight.w500),
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        height: uiWidth * 0.05,
                                      )
                                    ],
                                  ),
                                ],
                              )
                            ],
                          ),
                        ),
                      ),
                      // Dodatkowy odstęp na dole, aby można było przewinąć pod przycisk ustawień
                      SizedBox(height: uiWidth * 0.3),
                    ])),
                  ),
                ],
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                          width: uiWidth * 0.14,
                          height: uiWidth * 0.14,
                          margin: EdgeInsets.only(
                              bottom: uiWidth * 0.1, right: uiWidth * 0.1),
                          child: IconButton(
                              onPressed: () {
                                showModalBottomSheet(
                                  isScrollControlled: true,
                                  useSafeArea: true,
                                  // --- POPRAWKA DLA TABLETU W BOTTOM SHEET ---
                                  builder: (ctx) => Consumer(
                                    builder: (BuildContext context,
                                        WidgetRef modalRef, Widget? _) {
                                      final modalSettings =
                                          modalRef.watch(appSettingsProvider);
                                      final modalNotifier = modalRef
                                          .read(appSettingsProvider.notifier);

                                      // Również w modalu używamy ograniczonej szerokości
                                      return SafeArea(
                                        child: Center(
                                          heightFactor: 1,
                                          child: SizedBox(
                                            width: uiWidth,
                                            child: SingleChildScrollView(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 24),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  _MainMenuItemRow(
                                                    width: uiWidth,
                                                    leftPrimary: true,
                                                    isRightClickable: false,
                                                    isLeftSettings: true,
                                                    arrowForward: () {
                                                      modalNotifier
                                                          .cycleLicenseCategory(
                                                              step: 1);
                                                    },
                                                    arrowBack: () {
                                                      modalNotifier
                                                          .cycleLicenseCategory(
                                                              step: -1);
                                                    },
                                                    leftChild: Column(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Text(
                                                          modalSettings
                                                              .licenseCategory
                                                              .code,
                                                          style: TextStyle(
                                                            fontSize:
                                                                uiWidth * 0.1,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                        ),
                                                        Text(T.t("Kategoria")),
                                                      ],
                                                    ),
                                                    rightChild: Padding(
                                                      padding: EdgeInsets.all(
                                                          uiWidth * 0.05),
                                                      child: Transform.scale(
                                                        scale: 1.4,
                                                        child: Image.asset(
                                                          "assets/kat${modalSettings.licenseCategory.code}.png",
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  SizedBox(
                                                    height: rawHeight * 0.025,
                                                  ),
                                                  _MainMenuItemRow(
                                                    width: uiWidth,
                                                    leftPrimary: false,
                                                    isRightClickable: false,
                                                    isLeftSettings: true,
                                                    arrowForward: () {
                                                      modalNotifier
                                                          .cycleLanguage(
                                                              step: 1);
                                                    },
                                                    arrowBack: () {
                                                      modalNotifier
                                                          .cycleLanguage(
                                                              step: -1);
                                                    },
                                                    leftChild: Column(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Text(
                                                          modalSettings.language
                                                              .shortLabel,
                                                          style: TextStyle(
                                                            fontSize:
                                                                uiWidth * 0.1,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                        ),
                                                        Text(T.t("Język")),
                                                      ],
                                                    ),
                                                    rightChild: Padding(
                                                      padding: EdgeInsets.all(
                                                          uiWidth * 0.03),
                                                      child: Opacity(
                                                        opacity: 0.9,
                                                        child: Image.asset(
                                                          "assets/flag${modalSettings.language.shortLabel}.png",
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  SizedBox(
                                                    height: rawHeight * 0.025,
                                                  ),
                                                  // --- DODANY DOPISEK O ŹRÓDLE W JĘZYKU ANGIELSKIM ---
                                                  Padding(
                                                    padding:
                                                        EdgeInsets.symmetric(
                                                      horizontal:
                                                          uiWidth * 0.05,
                                                    ),
                                                    child: Text(
                                                      "Videos and questions are sourced from the official public database of the Polish Ministry of Infrastructure.",
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: TextStyle(
                                                        fontSize:
                                                            uiWidth * 0.025,
                                                        color: Colors.grey[600],
                                                        fontStyle:
                                                            FontStyle.italic,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  context: context,
                                );
                              },
                              icon: Icon(
                                Icons.settings,
                                size: uiWidth * 0.075,
                                color: const Color.fromARGB(199, 30, 30, 30),
                              ))),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
