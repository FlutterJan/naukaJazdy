import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/router/app_router.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

class ZnakiDrogowe extends StatelessWidget {
  const ZnakiDrogowe({super.key});

  @override
  Widget build(BuildContext context) {
    // --- LOGIKA SKALOWANIA DLA TABLETU ---
    final double rawWidth = MediaQuery.of(context).size.width;
    final double rawHeight = MediaQuery.of(context).size.height;
    // Ustalamy szerokość roboczą interfejsu (na telefonie = ekran, na tablecie max 600px)
    final double uiWidth = rawWidth > 600 ? 600 : rawWidth;

    Widget buildCategoryCard({
      required String label,
      required String imagePath,
      required Color textColor,
      required String categoryId,
      required String pageTitle,
    }) {
      return InkWell(
        borderRadius: BorderRadius.circular(30.0),
        onTap: () {
          final int index = roadSignCategoriesOrder
              .indexWhere((entry) => entry.id == categoryId);
          final int targetIndex = index >= 0 ? index : 0;
          context.push(
            '/knowledge/signs/$targetIndex',
            extra: SignsCategoryRouteArgs(
              categoryId: categoryId,
              title: pageTitle,
            ),
          );
        },
        child: Container(
          width: uiWidth * 0.4,
          height: uiWidth * 0.4,
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                spreadRadius: 1,
                blurRadius: 5,
                offset: const Offset(0, 3),
              ),
            ],
            color: Colors.white,
            borderRadius: BorderRadius.circular(30.0),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height: rawHeight * 0.01),
              ClipRRect(
                borderRadius: BorderRadius.circular(5.0),
                child: Image.asset(
                  imagePath,
                  width: uiWidth * 0.15,
                ),
              ),
              SizedBox(height: rawHeight * 0.01),
              Text(
                label,
                textAlign: TextAlign.center,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Inter',
                  color: textColor,
                  fontSize: uiWidth * 0.042,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget buildCategoryRow({
      required String text1,
      required String text2,
      required String image1,
      required String image2,
      required Color color1,
      required Color color2,
      required String category1,
      required String category2,
      required String name1,
      required String name2,
    }) {
      return Container(
        margin: EdgeInsets.only(bottom: rawHeight * 0.02, top: rawHeight * 0.01),
        width: uiWidth,
        child: Row(
          children: [
            SizedBox(width: uiWidth * 0.05),
            buildCategoryCard(
              label: text1,
              imagePath: image1,
              textColor: color1,
              categoryId: category1,
              pageTitle: name1,
            ),
            SizedBox(width: uiWidth * 0.1),
            buildCategoryCard(
              label: text2,
              imagePath: image2,
              textColor: color2,
              categoryId: category2,
              pageTitle: name2,
            ),
            SizedBox(width: uiWidth * 0.05),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color.fromRGBO(240, 240, 240, 1),
      appBar: AppBar(
        surfaceTintColor: const Color.fromRGBO(240, 240, 240, 1),
        backgroundColor: const Color.fromRGBO(240, 240, 240, 1),
        title: Text(
          T.t('Znaki drogowe'),
          textAlign: TextAlign.left,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            fontFamily: 'Inter',
            color: Color.fromARGB(210, 30, 30, 30),
          ),
        ),
        automaticallyImplyLeading: false,
        leading: (GoRouter.maybeOf(context)?.canPop() ??
                Navigator.of(context).canPop())
            ? IconButton(
                icon: Container(
                  margin: const EdgeInsets.only(left: 8),
                  child: const Icon(Icons.arrow_back_ios),
                ),
                onPressed: () {
                  if (GoRouter.maybeOf(context)?.canPop() ?? false) {
                    context.pop();
                  } else {
                    Navigator.of(context).maybePop();
                  }
                },
              )
            : null,
      ),
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: SingleChildScrollView(
            child: Column(
              children: [
                buildCategoryRow(
                  text1: T.t('Znaki\nnakazu'),
                  text2: T.t('Znaki\nzakazu'),
                  image1: 'assets/znakiNakazu.png',
                  image2: 'assets/znakiZakazu.png',
                  color1: const Color.fromARGB(150, 58, 96, 231),
                  color2: const Color.fromARGB(150, 211, 15, 15),
                  category1: 'mandatory',
                  category2: 'prohibition',
                  name1: T.t('Znaki nakazu'),
                  name2: T.t('Znaki zakazu'),
                ),
                buildCategoryRow(
                  text1: T.t('Znaki\npoziome'),
                  text2: T.t('Znaki\ndodatkowe'),
                  image1: 'assets/znakiPoziome.png',
                  image2: 'assets/znakiDodatkowe.png',
                  color1: const Color.fromARGB(150, 60, 60, 60),
                  color2: const Color.fromARGB(150, 211, 15, 15),
                  category1: 'horizontal',
                  category2: 'additional',
                  name1: T.t('Znaki poziome'),
                  name2: T.t('Znaki dodatkowe'),
                ),
                buildCategoryRow(
                  text1: T.t('Sygnalizacja\nświetlna'),
                  text2: T.t('Znaki\ninformacyjne'),
                  image1: 'assets/traffic-light.png',
                  image2: 'assets/znakInformacyjny.png',
                  color1: const Color.fromARGB(146, 55, 141, 94),
                  color2: const Color.fromARGB(150, 58, 96, 231),
                  category1: 'traffic_lights',
                  category2: 'information',
                  name1: T.t('Sygnalizacja Świetlna'),
                  name2: T.t('Znaki informacyjne'),
                ),
                buildCategoryRow(
                  text1: T.t('Znaki\nostrzegawcze'),
                  text2: T.t('Znaki\nuzupełniające'),
                  image1: 'assets/znakiOstrzegawcze.png',
                  image2: 'assets/znakiUzupełniajace.png',
                  color1: const Color.fromARGB(148, 211, 123, 15),
                  color2: const Color.fromARGB(150, 58, 96, 231),
                  category1: 'warning',
                  category2: 'complementary',
                  name1: T.t('Znaki ostrzegawcze'),
                  name2: T.t('Znaki uzupełniające'),
                ),
                buildCategoryRow(
                  text1: T.t('Tabliczki\ndo znaków'),
                  text2: T.t('Znaki\nkierunkowe'),
                  image1: 'assets/tabliczkiDoZnaków.jpg',
                  image2: 'assets/znakiKierunkowe.png',
                  color1: const Color.fromARGB(180, 211, 168, 15),
                  color2: const Color.fromARGB(146, 55, 141, 94),
                  category1: 'plates',
                  category2: 'direction',
                  name1: T.t('Tabliczki do znaków'),
                  name2: T.t('Znaki kierunkowe'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
