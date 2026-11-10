import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/data/repositories/progress_repository.dart';
import 'package:nauka_jazdy/listyTestow.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

class Testy extends ConsumerStatefulWidget {
  const Testy({super.key});

  @override
  ConsumerState<Testy> createState() => _TestyState();
}

class _TestyState extends ConsumerState<Testy> {
  int _aktualnyKategoriaIndex = LicenseCategory.b.legacyIndex;
  bool _isLoading = true;
  Map<int, int> _testScoresPercent = {};
  List<List<int>> _currentTestList = const <List<int>>[];

  int get _liczbaTestow => _currentTestList.length;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<int> pobierzKategoriaIndex() async {
    return ref.read(appSettingsProvider).licenseCategory.legacyIndex;
  }

  List<List<int>> _getTestListForCategory(int categoryIndex) {
    switch (categoryIndex) {
      case 0:
        return listy().tabelaA;
      case 1:
        return listy().tabelaB;
      case 2:
        return listy().tabelaC;
      case 3:
        return listy().tabelaD;
      case 4:
        return listy().tabelaT;
      default:
        return listy().tabelaB;
    }
  }

  Future<void> _loadAllTestScores() async {
    final prefs = await SharedPreferences.getInstance();
    Map<int, int> loadedScores = {};

    for (int i = 0; i < _liczbaTestow; i++) {
      String key = 'test_result_kat_${_aktualnyKategoriaIndex}_index_$i';
      String? jsonData = prefs.getString(key);

      if (jsonData != null) {
        try {
          Map<String, dynamic> testData = jsonDecode(jsonData);
          int score = testData['score'] ?? 0;
          int maxPoints = testData['maxPoints'] ?? 74;
          int percentage = 0;
          if (maxPoints > 0) {
            percentage = ((score / maxPoints) * 100).round();
          }
          loadedScores[i] = percentage;
        } catch (e) {
          print("Błąd parsowania JSON dla klucza $key: $e");
          loadedScores[i] = 0;
        }
      } else {
        loadedScores[i] = 0;
      }
    }

    if (mounted) {
      setState(() {
        _testScoresPercent = loadedScores;
      });
    }
  }

  Future<void> _loadInitialData() async {
    int pobranyIndeksKategorii = await pobierzKategoriaIndex();

    if (mounted) {
      setState(() {
        _aktualnyKategoriaIndex = pobranyIndeksKategorii;
        _currentTestList = _getTestListForCategory(_aktualnyKategoriaIndex);
      });
    }

    await _loadAllTestScores();

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // --- ZMIANA: Funkcja budująca POJEDYNCZY kafelek ---
  Widget buildTestTile(BuildContext context, int index) {
    // Sprawdzenie, czy test istnieje w liście
    bool hasTest = index < _currentTestList.length;

    // Jeśli test wykracza poza zakres (np. pętla idzie do 20, a testów jest 15), zwracamy pusty widget
    if (!hasTest) return const SizedBox();

    double screenWidth = MediaQuery.of(context).size.width;
    bool isTablet = screenWidth > 600;

    // --- LOGIKA SKALOWANIA (jak w pliku Kategorie) ---
    // Na tablecie stały rozmiar (220), na telefonie 40% szerokości
    double kafelSize = isTablet ? 220 : screenWidth * 0.4;
    double fontSizePercent = isTablet ? 18 : screenWidth * 0.045;
    double fontSizeTitle = isTablet ? 16 : screenWidth * 0.04;

    int percent = _testScoresPercent[index] ?? 0;

    return InkWell(
      borderRadius: BorderRadius.circular(30),
      onTap: () async {
        await context.push(
          '/exam/simulation/$index',
          extra: TestSimulationRouteArgs(
            currentScore: 0,
            kategoriaPrawaJazdy: _aktualnyKategoriaIndex,
            index: _currentTestList[index],
            currentPos: 0,
          ),
        );
        if (mounted) {
          _loadInitialData();
        }
      },
      child: Container(
        width: kafelSize,
        height: kafelSize,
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            SizedBox(
              width: kafelSize * 0.5, // Zachowujemy proporcje 50% kafelka
              height: kafelSize * 0.5,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      backgroundColor: const Color.fromARGB(20, 39, 47, 61),
                      strokeWidth: 2,
                      value: percent / 100,
                      color: percent > 91
                          ? const Color.fromARGB(120, 94, 159, 78)
                          : const Color.fromARGB(120, 39, 47, 61),
                    ),
                  ),
                  Text(
                    "$percent%",
                    style: TextStyle(
                        color: percent > 91
                            ? const Color.fromARGB(190, 69, 119, 56)
                            : const Color.fromARGB(160, 39, 47, 61),
                        fontSize: fontSizePercent,
                        letterSpacing: -1,
                        height: 0, // Reset heightu dla lepszego centrowania
                        fontWeight: FontWeight.w400),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                "${T.t('test')} ${index + 1}", // <--- TŁUMACZENIE
                softWrap: true,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: const Color.fromARGB(160, 39, 47, 61),
                    fontSize: fontSizeTitle,
                    height: 1.2,
                    letterSpacing: -1,
                    fontWeight: FontWeight.w400),
              ),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    T.syncFromLanguage(settings.language);
    ref.listen<AppSettingsState>(appSettingsProvider, (previous, next) {
      if (previous?.licenseCategory != next.licenseCategory) {
        _loadInitialData();
      }
    });
    ref.listen<int>(progressRevisionProvider, (previous, next) {
      _loadInitialData();
    });

    double screenWidth = MediaQuery.of(context).size.width;
    bool isTablet = screenWidth > 600;
    final GoRouter? router = GoRouter.maybeOf(context);
    final bool canPop = router?.canPop() ?? Navigator.of(context).canPop();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: canPop
            ? IconButton(
                icon: Container(
                    margin: const EdgeInsets.only(left: 8),
                    child: const Icon(Icons.arrow_back_ios)),
                onPressed: () {
                  if (router?.canPop() ?? false) {
                    context.pop();
                  } else {
                    Navigator.of(context).maybePop();
                  }
                },
              )
            : null,
        surfaceTintColor: Colors.transparent,
        backgroundColor: const Color.fromRGBO(240, 240, 240, 1),
      ),
      backgroundColor: const Color.fromRGBO(240, 240, 240, 1),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : isTablet
              // --- WIDOK DLA TABLETU (GRID) ---
              ? GridView.builder(
                  padding: const EdgeInsets.all(30),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 250, // Maksymalna szerokość jak w Kategorie
                    mainAxisSpacing: 30,
                    crossAxisSpacing: 30,
                    childAspectRatio: 1.0,
                  ),
                  itemCount: _liczbaTestow,
                  itemBuilder: (context, index) => buildTestTile(context, index),
                )
              // --- WIDOK DLA TELEFONU (Twój oryginalny układ) ---
              : SingleChildScrollView(
                  child: Column(
                    children: [
                      for (int i = 0; i < _liczbaTestow; i += 2)
                        Padding(
                          padding: EdgeInsets.only(
                              bottom: MediaQuery.of(context).size.height * 0.05),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              buildTestTile(context, i),
                              // Sprawdzenie czy istnieje drugi element w parze
                              if (i + 1 < _liczbaTestow)
                                buildTestTile(context, i + 1)
                              else
                                // Pusty kontener o szerokości kafelka, by zachować wyrównanie
                                SizedBox(width: screenWidth * 0.4),
                            ],
                          ),
                        )
                    ],
                  ),
                ),
    );
  }
}