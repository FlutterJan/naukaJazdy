import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/tlumaczenia.dart'; // Dodany import

class Koniec extends StatelessWidget {
  const Koniec({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromRGBO(240, 240, 240, 1),
        leading: IconButton(
          icon: Container(
              margin: const EdgeInsets.only(left: 8),
              child: const Icon(Icons.arrow_back_ios)),
          onPressed: () {
            final GoRouter? router = GoRouter.maybeOf(context);
            if (router?.canPop() ?? false) {
              context.pop();
            } else if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              router?.go('/learn');
            }
          },
        ),
      ),
      backgroundColor: const Color.fromRGBO(240, 240, 240, 1),
      body: Center(
        // Usunięto 'const'
        child: Text(
          // Użycie tłumaczenia
          T.t("Gratulacje!\nPrzerobiłeś wszystkie pytania z tej kategorii."),
          textAlign: TextAlign.center, // Opcjonalnie: centruje tekst wielowierszowy
        ),
      ),
    );
  }
}