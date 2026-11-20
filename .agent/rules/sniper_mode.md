---
trigger: always_on
description: Bezwzględne zasady Trybu Snajpera (ekonomia tokenów, jakość AAA bez TODO, transakcyjność queue.md + CODE_MAP.md + git commit)
---

# 🎯 TRYB SNAJPERA (SNIPER MODE) — BEZWZGLĘDNE ZASADY WYKONANIA

Podczas realizacji zadań w projekcie `nauka_jazdy` (szczególnie zadań z kolejki `queue.md`) bezwzględnie przestrzegaj poniższych 3 zasad:

## 1. EKONOMIA TOKENÓW
- **Zawsze zaczynaj od przeczytania `docs/CODE_MAP.md`** (oraz nagłówka tablicy postępu w `queue.md`).
- **Nie skanuj całego repozytorium** (`find`, szerokie `grep`), jeśli ścieżki plików, klasy i providery są już opisane w `docs/CODE_MAP.md`. Otwieraj przez `read_file` wyłącznie te pliki i zakresy linii, które bezpośrednio modyfikujesz.
- **Odpowiedzi na czacie ogranicz do maksimum 2 krótkich zdań** — zero lania wody, zero ponownego streszczania specyfikacji; cała moc obliczeniowa i tokeny mają iść bezpośrednio w kod produkcyjny i testy.

## 2. JAKOŚĆ AAA I ZERO PROWIZORKI
- **Całkowity zakaz** używania `// TODO`, `placeholder`, pustych metod, zmyślonych danych prawnych czy uproszczonych stylów.
- Każdy element UI, logiki i bazy danych ma być **skończony w 100% produkcyjnie**:
  - pełne stany `hover / active / disabled / focus` oraz obsługa klawiatury na laptopach (`>= 1024 px`),
  - płynne animacje respektujące `reduceMotion` oraz kolory z `context.appColors` (`AppColors`) i typografia `AppTypography` (`Inter`),
  - kompletna obsługa błędów i przypadków brzegowych, czyste i silne typowanie Dart bez `dynamic`,
  - 100% zgodność merytoryczna z polskim Prawem o ruchu drogowym (stan prawny 2026) i Rozporządzeniem w sprawie znaków i sygnałów drogowych.

## 3. TRANSAKCYJNOŚĆ (ODPORNOŚĆ NA LIMIT)
Po zrobieniu każdego pojedynczego zadania z `queue.md` (lub `docs/QUEUE.md`) wykonaj w jednej transakcji:
1. **(a) Weryfikacja w terminalu:** uruchom `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze` oraz dedykowany test z promptu (`flutter test --no-pub <ścieżka_testu>`) i natychmiast napraw wszelkie błędy lub ostrzeżenia.
2. **(b) Aktualizacja mapy kodu:** dopisz nowo utworzone pliki i główne klasy w **1 zwięzłej linijce** do `docs/CODE_MAP.md`.
3. **(c) Odhaczenie zadania:** zmień w `queue.md` (zarówno w Tablicy Postępu na górze, jak i w nagłówku specyfikacji promptu) status ukończonego zadania z `- [ ]` na `- [x]`.
4. **(d) Commit Git:** wykonaj w terminalu `git add -A && git commit -m "Queue: ukończono zadanie [numer]"`.
