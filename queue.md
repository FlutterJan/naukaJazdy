# 🚀 QUEUE.MD — Rozbudowa Merytoryczna i Pedagogiczna Kursu OSK 2.0 (Poziom Ekspercki)
## 36 Ultra-Szczegółowych Promptów dla Modelu Hydrogen (Prompty 01–36)

> **INSTRUKCJA STERUJĄCA DLA AGENTA (TRYB SNAJPERA):**
> 1. Zawsze zaczynaj od przeczytania `docs/CODE_MAP.md` i znajdź pierwszy niezaznaczony prompt `- [ ]` poniżej.
> 2. Realizuj **100% wymagań promptu** — zero skrótów, zero ogólników, zero zmyślonych przepisów (stan prawny RP: **2026**, Ustawa Prawo o ruchu drogowym + Rozporządzenie w sprawie znaków i sygnałów drogowych + Rozporządzenie w sprawie szkolenia i egzaminowania).
> 3. Po wdrożeniu: uruchom `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze` oraz wskazane testy (`flutter test --no-pub ...`), dopisz zmiany do `docs/CODE_MAP.md`, odhacz `- [x]` w Tablicy Postępu i nagłówku promptu w `queue.md`, a następnie wykonaj `git add -A && git commit -m "Queue: ukończono zadanie [numer]"`.

---

## 📊 Tablica Postępu — Rozbudowa Merytoryczna OSK 2.0 (Prompty 01–36)

### BLOK M1: Architektura Wykładów 2.0 (Diagramy, Tabele Porównawcze, Mikro-Pytania, Mnemotechniki)
- [x] **PROMPT 01:** Rozbudowa modeli `OskLessonSlide` i `OskModule` (`legalBasisPl`, `mnemonicTipPl`, `practicalExamplePl`, `comparisonRows`, `visualDiagramId`, `inlineCheckQuestion`) z zachowaniem pełnej kompatybilności JSON
- [x] **PROMPT 02:** Silnik wektorowych diagramów dydaktycznych w wykładach (`OskSlideVisualDiagramPainter`) — 14 schematów sytuacyjnych 1:1 (6 postaw policjanta, suwak, korytarz życia, odwoływanie zakazów, parkowanie `10/15/1,5m`, trójkąt, martwe pole, wyprzedzanie `2 vs 3` pasy)
- [ ] **PROMPT 03:** Przebudowa odtwarzacza `OskLecturePlayerScreen` na interaktywną lekcję 2.0 (Karty Porównawcze „Wolno vs Nie wolno”, Podstawa prawna, Mnemotechnika 5s, Przykład z trasy WORD oraz Mikro-Pytanie Kontrolne na slajdzie)
- [ ] **PROMPT 04:** Precyzyjny dobór pytań w `OskModuleCheckpointQuizScreen` — filtrowanie pytań z bazy Ministerstwa po słowach kluczowych i kodach znaków danego modułu + raport luk wiedzy modułu
- [ ] **PROMPT 05:** Rozszerzenie struktury kursu z 15 do **22 pełnych Modułów Wykładowych (30 godzin lekcyjnych)** z bezpieczną migracją zapisanego postępu kursantów w `OskCourseRepository`
- [ ] **PROMPT 06:** Przebudowa `OskCourseRoadmapScreen` i `OskStudentTrainingCardScreen` pod 22 moduły pogrupowane w 4 bloki tematyczne (*Przepisy i Znaki*, *Manewry i Bezpieczeństwo*, *Pojazd i Technika*, *Ratownictwo i Prawo*)

### BLOK M2: Kompletna Encyklopedyczna Treść Wszystkich 22 Modułów Wykładowych (Po 10–12 Bogatych Slajdów na Moduł)
- [ ] **PROMPT 07:** **Moduł 01 (2h):** Podstawowe pojęcia PoRD (art. 2), rodzaje dróg, skrzyżowania vs wyjazdy, zasada ostrożności i hierarchia norm (art. 3–5) — 10 głębokich slajdów
- [ ] **PROMPT 08:** **Moduł 02 (1h):** Obszar zabudowany (`D-42/43`), Strefa zamieszkania (`D-40/41`), Strefa ruchu (`D-52/53`) i Droga wewnętrzna — pełna matryca porównawcza praw i obowiązków
- [ ] **PROMPT 09:** **Moduł 03 (2h):** Kierujący ruchem (6 postaw policjanta z diagramami, uprawnione służby) oraz Sygnalizacja świetlna (`S-1..S-7`, strzałka warunkowa `S-2`, sygnalizatory dla tramwajów i rowerów)
- [ ] **PROMPT 10:** **Moduł 04 (1h):** Znaki ostrzegawcze (`A-1..A-34`) — odległości ustawiania (`do 100 m` vs `150–300 m`), tabliczki `T-1/T-2/T-3` i wszystkie haczyki WORD
- [ ] **PROMPT 11:** **Moduł 05 (1h):** Znaki zakazu (`B-1..B-44`) cz. 1 — zakazy ruchu, wjazdu (`B-1` vs `B-2`), skrętu/zawracania (`B-21` vs `B-23`), wyprzedzania (`B-25` vs `B-26`), masy i wymiary (`B-15..B-19`)
- [ ] **PROMPT 12:** **Moduł 06 (1h):** Znaki zakazu (`B`) cz. 2 — prędkość (`B-33`, `B-43`), zatrzymanie/postój (`B-35`, `B-36`, `B-37`, `B-38`, `B-39`, `T-25a/b/c`) oraz **twarde reguły odwoływania zakazów**
- [ ] **PROMPT 13:** **Moduł 07 (1h):** Znaki nakazu (`C-1..C-19`) i znaki informacyjne (`D-1..D-53`) — `C-13/16` (pozioma vs pionowa), pierwszeństwo, jednokierunkowe, buspasy, drogi `S` i `A`
- [ ] **PROMPT 14:** **Moduł 08 (1h):** Znaki kierunku (`E`), uzupełniające (`F`), dodatkowe (`G`), tabliczki (`T`) i znaki poziome (`P-1..P-25`, strzałki `P-8`, `P-21`, żółte oznakowanie tymczasowe)
- [ ] **PROMPT 15:** **Moduł 09 (2h):** Pierwszeństwo na skrzyżowaniach cz. 1 — skrzyżowania równorzędne (`A-5`), skręt w lewo, tramwaj na równorzędnym, zakaz wjazdu bez możliwości zjazdu (`art. 25 ust. 4`), włączanie się do ruchu
- [ ] **PROMPT 16:** **Moduł 10 (2h):** Pierwszeństwo na skrzyżowaniach cz. 2 — łamane pierwszeństwo (`D-1+T-6a` vs `A-7+T-6c`), `B-20 STOP`, ronda (`C-12` z `A-7` i bez `A-7`, ronda wielopasmowe, tramwaj na rondzie)
- [ ] **PROMPT 17:** **Moduł 11 (1h):** Prędkość dopuszczalna (wszystkie pojazdy 2026), prędkość bezpieczna, bezpieczny odstęp (`v/2` na ekspresowej i autostradzie), fizyka drogi zatrzymania
- [ ] **PROMPT 18:** **Moduł 12 (2h):** Wyprzedzanie (`art. 24 PoRD`) — wszystkie warunki, wyprzedzanie z prawej strony (`2 vs 3 pasy`), zakazy wyprzedzania, obowiązki wyprzedzanego, wyprzedzanie pojazdów uprzywilejowanych
- [ ] **PROMPT 19:** **Moduł 13 (1h):** Omijanie, wymijanie, zmiana pasa ruchu, **jazda na suwak (`art. 22 ust. 4a`)**, zawracanie i cofanie (wszystkie ustawowe zakazy!)
- [ ] **PROMPT 20:** **Moduł 14 (1h):** Zatrzymanie i postój (`art. 46–50 PoRD`) — wszystkie zakazy z metrami (`10 m / 15 m / 1,5 m`), parkowanie na chodniku (`T-30`), lewa krawędź jezdni, odholowanie pojazdu
- [ ] **PROMPT 21:** **Moduł 15 (1h):** Piesi (`D-6`), rowerzyści (`D-6a/b`, śluza rowerowa, odstęp 1 m), hulajnogi elektryczne, UTO i UWR (pełny stan prawny 2026)
- [ ] **PROMPT 22:** **Moduł 16 (1h):** Przejazdy kolejowe (kat. A–F, słupki `G-1a/b/c`, utknięcie między rogatkami) oraz tramwaje, autobusy (`art. 18`), autobus szkolny i **pojazdy uprzywilejowane + korytarz życia**
- [ ] **PROMPT 23:** **Moduł 17 (1h):** Autostrady (`D-9`), drogi ekspresowe (`D-7`), tunele (`D-37`, odstęp 5 m!) oraz postępowanie przy awarii (trójkąt `100m/30-50m/0m`, kamizelka, holowanie)
- [ ] **PROMPT 24:** **Moduł 18 (1h):** Światła zewnętrzne pojazdu (9 rodzajów, `dzienne vs mijania`, `przeciwmgłowe tylne < 50 m`, `długie`, `awaryjne`) i jazda w trudnych warunkach atmosferycznych
- [ ] **PROMPT 25:** **Moduł 19 (1h):** Przewóz osób, dzieci (`150/135 cm`, wyłączenie Airbagu), pasy bezpieczeństwa (zwolnienia), ładunki (`0,5 m` przód / `2,0 m` tył) oraz **przyczepy (`Kat. B` 3,5t+750kg=4,25t vs `Kod 96` vs `B+E`)**
- [ ] **PROMPT 26:** **Moduł 20 (2h):** Budowa pojazdu, Zadanie 1 na placu WORD (płyny, światła, opony `1,6 mm`), systemy ABS/ESP/ASR, **nowoczesne ADAS + auta elektryczne (EV) / hybrydy** i Eco-Driving
- [ ] **PROMPT 27:** **Moduł 21 (2h):** Pierwsza pomoc przedmedyczna (ERC 2026) i wypadek (`art. 44`) — ocena `10 s`, **RKO dorośli (30:2) vs dzieci/niemowlęta (5 wdechów)**, **AED krok po kroku**, chwyt Rauteka, krwotoki, oparzenia, zadławienia, wstrząs
- [ ] **PROMPT 28:** **Moduł 22 (2h):** Dokumenty, badania techniczne (`3-2-1`), OC/AC, alkohol (`0,2‰` vs `0,5‰`), punkty karne (`20 vs 24`, ważność 1 rok), recydywa, zatrzymanie prawa jazdy i **Egzamin Państwowy WORD od kuchni**

### BLOK M3: Pogłębienie Modułów Specjalistycznych, Praktyki, 4 Języków i Certyfikacja Merytoryczna
- [ ] **PROMPT 29:** Głęboka rozbudowa modułu motocyklowego `Kat. A/A1/A2/AM` (przeciwskręt, hamowanie w zakręcie, jazda z pasażerem i w grupie, szczegółowe kryteria i czasy zadań placowych WORD)
- [ ] **PROMPT 30:** Głęboka rozbudowa modułu zawodowego `Kat. C/C+E/D` (Tachograf G2V2, Pakiet Mobilności, prom/pociąg, załoga 2-osobowa, mocowanie ładunków EN 12195, retarder i przewóz osób `Kat. D`)
- [ ] **PROMPT 31:** Głęboka rozbudowa modułu `Kat. T / B+E` (kategorie przyczep O1/O2, hamulec najazdowy vs pneumatyczny, nacisk na sprzęg, pojazdy wolnobieżne i ponadgabarytowe)
- [ ] **PROMPT 32:** Rozbudowa Trenera Pierwszej Pomocy (`OskFirstAidInteractiveTrainerScreen`) i Symulatora Placu WORD (`OskManeuveringYardSimulatorScreen`) o moduł AED, zadławienia, oparzenia oraz wszystkie 3 rodzaje parkowania
- [ ] **PROMPT 33:** Aktualizacja trybu dwujęzycznego obcokrajowców (`OskForeignStudentBilingualHelper`) i słownika pojęć dla wszystkich 22 modułów (`PL + UA/EN/DE`)
- [ ] **PROMPT 34:** Automatyczny Audytor Głębokości i Zgodności Prawnej Kursu OSK (`test/features/osk/osk_curriculum_depth_and_accuracy_test.dart`) — walidacja 22 modułów, min. 220 slajdów, mikro-pytań i zakaz przestarzałych przepisów
- [ ] **PROMPT 35:** Aktualizacja i przejście 100% testów OSK, Kiosku, Panelu Admina, Harmonogramu Grup (22 bloki = 30h) oraz testów E2E B2B pod architekturę 22 modułów
- [ ] **PROMPT 36:** 🏆 Finałowa Certyfikacja Merytoryczna OSK 2.0 — `flutter analyze` (0 błędów), 100% zielonych testów i `flutter build web --release`

---

## 🛠️ SZCZEGÓŁOWE SPECYFIKACJE PROMPTÓW (01–36)

---

### - [x] PROMPT 01: Rozbudowa modeli `OskLessonSlide` i `OskModule` pod Wykłady 2.0

```text
ZADANIE:
Rozbuduj modele w `lib/features/osk/models/osk_course_models.dart`, aby każdy slajd wykładowy OSK wspierał pełną dydaktykę klasy premium (podstawa prawna, tabela porównawcza „Wolno vs Nie wolno”, mnemotechnika, przykład z trasy WORD, kod diagramu wektorowego oraz wbudowane mikro-pytanie kontrolne).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dodaj w `lib/features/osk/models/osk_course_models.dart` nowe niemodyfikowalne klasy pomocnicze:
   - `OskSlideComparisonRow`: `leftLabelPl`, `rightLabelPl`, `leftGood` (bool), `rightGood` (bool) — do prezentacji kontrastów typu `B-35 (postój >1 min zabroniony)` vs `B-36 (zakaz nawet 1s zatrzymania)` lub `Wolno` vs `Zabronione`.
   - `OskSlideInlineCheck`: `questionPl`, `optionsPl` (`List<String>`, 2 lub 3 odpowiedzi), `correctOptionIndex` (`int`), `explanationPl`.
2. Rozszerz `OskLessonSlide` o opcjonalne (wstecznie kompatybilne z `toJson`/`fromJson`) pola:
   - `final String? legalBasisPl;` (np. `'Art. 26 ust. 1 Ustawy Prawo o ruchu drogowym'`),
   - `final String? mnemonicTipPl;` (np. `'B-35 = JEDNA kreska = zakaz postoju (długiego). B-36 = DWIE kreski (X) = zakaz WSZYSTKIEGO (nawet na 1 sekundę)!'`),
   - `final String? practicalExamplePl;` (krótki opis prawdziwej sytuacji z egzaminu praktycznego w mieście),
   - `final String? visualDiagramId;` (identyfikator wektorowego diagramu w `OskSlideVisualDiagramPainter`),
   - `final List<OskSlideComparisonRow> comparisonRows;` (domyślnie `const []`),
   - `final OskSlideInlineCheck? inlineCheck;`
3. Rozszerz `OskModule` o pole `final OskModuleBlock block;` (`enum OskModuleBlock { rulesAndSigns, maneuversAndSafety, vehicleAndTech, rescueAndLaw }`).
4. Zaktualizuj `copyWith`, `toJson`, `fromJson`, `==` i `hashCode`, dopisz test jednostkowy `test/features/osk/osk_course_models_v2_test.dart` i uruchom `flutter analyze` oraz `flutter test`.
```

---

### - [x] PROMPT 02: Silnik wektorowych diagramów dydaktycznych w wykładach (`OskSlideVisualDiagramPainter`)

```text
ZADANIE:
Stwórz w `lib/features/osk/widgets/osk_slide_visual_diagram.dart` silnik wektorowych diagramów dydaktycznych (`CustomPainter`) wyświetlanych bezpośrednio wewnątrz slajdów wykładowych na podstawie `slide.visualDiagramId`, tak aby kursant nie uczył się tylko ze ściany tekstu, ale widział jasne rysunki sytuacyjne.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
Zaimplementuj 14 czystych, czytelnych w Dark i Light Mode diagramów wektorowych (z polskimi etykietami i strzałkami):
1. `'road_hierarchy_pyramid'` — 4-stopniowa piramida hierarchii norm (`1. Policjant -> 2. Światła -> 3. Znaki -> 4. Prawa ręka`).
2. `'police_gestures_6'` — wszystkie 6 podstawowych postaw policjanta kierującego ruchem (przód/tył = STOP, bok = JEDŹ, ręka podniesiona = ZMIANA/UWAGA, tarcza/latarka).
3. `'prohibition_cancel_intersection'` — schemat kiedy skrzyżowanie odwołuje zakaz (`B-33`/`B-25`), a kiedy wyjazd z posesji/drogi gruntowej lub strefa `B-43` NIE odwołuje.
4. `'warning_sign_distances'` — porównanie odległości znaków ostrzegawczych `A` (`do 100 m` przy `<=60 km/h` vs `150–300 m` przy `>60 km/h`).
5. `'broken_priority_t6'` — schemat porównawczy `D-1 + T-6a` vs `A-7 + T-6c` (dwóch na głównej + zasada prawej ręki).
6. `'roundabout_types'` — rondo z `A-7 + C-12` vs rondo bez `A-7` (równorzędne!) + pierwszeństwo tramwaju zjeżdżającego.
7. `'overtaking_right_side'` — wyprzedzanie z prawej strony: 2 pasy wyznaczone w obszarze zabudowanym vs 3 pasy poza obszarem zabudowanym.
8. `'zipper_merge_suwak'` — schemat jazdy na suwak (`2 -> 1` oraz `3 -> 2` wyłącznie w warunkach zatoru!).
9. `'parking_distances_49'` — zwymiarowany rysunek zakazów zatrzymywania `10 m` od przejścia/skrzyżowania/przejazdu, `15 m` od przystanku, `1,5 m` dla pieszych na chodniku.
10. `'emergency_corridor'` — korytarz życia na drodze 2-pasmowej oraz 3-pasmowej (środkowy i prawy pas w prawo, lewy w lewo).
11. `'breakdown_triangle_distances'` — odległości trójkąta ostrzegawczego (`100 m` autostrada/ekspresowa, `30–50 m` poza miastem, `0–1 m` w mieście).
12. `'blind_spot_mirrors'` — widok auta z góry pokazujący strefy widoczne w lusterkach oraz **martwe pole** po bokach.
13. `'loading_overhang_limits'` — dopuszczalne wystawanie ładunku (`0,5 m` z przodu / `1,5 m` od siedzenia, `2,0 m` z tyłu, powyżej `0,5 m` z tyłu obowiązkowa chorągiewka/oznakowanie).
14. `'braking_reaction_components'` — pasek Drogi Zatrzymania = `Droga Reakcji (1s)` + `Droga Hamowania`.

Napisz test widżetowy `test/features/osk/osk_slide_visual_diagram_test.dart` renderujący wszystkie 14 diagramów bez błędów.
```

---

### - [ ] PROMPT 03: Przebudowa `OskLecturePlayerScreen` na interaktywną lekcję 2.0

```text
ZADANIE:
Przebuduj `lib/features/osk/presentation/osk_lecture_player_screen.dart`, aby w pełni prezentował rozbudowaną strukturę dydaktyczną `OskLessonSlide` (diagramy wektorowe, tabele porównawcze, podstawę prawną, mnemotechnikę, przykład z WORD i interaktywne mikro-pytanie kontrolne na slajdzie).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Kolejność bloków wizualnych wewnątrz karty slajdu (czytelna na telefonie i 16:9 na laptopie):
   - Pigułka podstawy prawnej (`legalBasisPl`, np. `⚖️ Art. 26 ust. 1 PoRD`),
   - Diagram wektorowy (`OskSlideVisualDiagram`, jeśli `visualDiagramId != null`) + oficjalne tarcze znaków SVG (`relatedSignCodes`),
   - Czytelne akapity treści (`bodyParagraphsPl`),
   - Tabela porównawcza (`comparisonRows`) w układzie 2-kolumnowym z zielonym `✓` / czerwonym `✕`,
   - Karta „💡 Złota Zasada”, Karta „🧠 Jak zapamiętać w 5 sekund” (`mnemonicTipPl`), Karta „🚗 W praktyce na trasie WORD” (`practicalExamplePl`) oraz „⚠️ Pułapka WORD”,
   - **Interaktywne Mikro-Pytanie Kontrolne (`inlineCheck`)** na dole slajdu: kursant klika odpowiedź, dostaje natychmiastowe wyjaśnienie (`explanationPl`) i zielony/czerwony feedback! Jeśli slajd ma `inlineCheck`, przycisk „Następny slajd” zachęca do udzielenia odpowiedzi na mikro-pytanie przed przejściem dalej (bez blokowania, jeśli slajd jest już wcześniej zaliczony).
2. Zachowaj pełną zgodność z `OskStudyTimerService`, `QuestionTtsService`, skrótami klawiszowymi i trybem dwujęzycznym.
3. Zaktualizuj/dopisz test `test/features/osk/osk_lecture_player_v2_test.dart`.
```

---

### - [ ] PROMPT 04: Precyzyjny dobór pytań do testów modułowych w `OskModuleCheckpointQuizScreen`

```text
ZADANIE:
Ulepsz algorytm doboru pytań w `lib/features/osk/presentation/osk_module_checkpoint_quiz_screen.dart` (oraz wydziel czysty serwis `lib/features/osk/services/osk_module_quiz_selector.dart`), tak aby test na końcu każdego z 22 modułów sprawdzał dokładnie wiedzę z TEGO modułu, a nie przypadkowe pytania z szerokiego worka.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Problem obecny: jeśli 4 różne moduły wskazują na ten sam duży dział CSV (np. *Pierwszeństwo przejazdu* lub *Manewry na drodze*), quiz potrafił zapytać o wyprzedzanie w module o cofaniu albo o światła w module o rondach!
2. Dodaj w `OskModule` pole `final List<String> topicKeywordsPl;` oraz `relatedSignCodes` zbierane ze slajdów modułu:
   - `OskModuleQuizSelector` punktuje pytania z `QuestionRepository` (z działów `relatedThematicCategoryIndices`):
     - `+10 pkt` za dopasowanie kodu znaku ze slajdów modułu (przez `QuestionSignLinkerService`),
     - `+5 pkt` za obecność słów kluczowych modułu (`topicKeywordsPl`) w treści pytania lub wyjaśnieniu,
     - `+3 pkt` jeśli kursant wcześniej nie rozwiązywał pytania lub popełnił w nim błąd.
   - Zwiększ długość testu kontrolnego modułu z `10` do **`12 pytań`** (próg zaliczenia nadal `>= 80%`, czyli min. `10/12` poprawnych!).
3. Na ekranie podsumowania quizu wyświetl dokładny rozkład błędnych pytań z przyciskiem *„Wróć do konkretnego slajdu z tym tematem”*.
4. Napisz test jednostkowy `test/features/osk/osk_module_quiz_selector_test.dart`.
```

---

### - [ ] PROMPT 05: Rozszerzenie architektury kursu z 15 do 22 Modułów Wykładowych (30h) + Migracja Postępu

```text
ZADANIE:
Przygotuj architekturę `lib/features/osk/data/osk_course_curriculum_catalog.dart` oraz `lib/features/osk/repositories/osk_course_repository.dart` pod **22 Moduły Wykładowe (suma = 30 godzin lekcyjnych)** i zapewnij bezpieczną migrację postępów kursantów, którzy mieli już zapisane dane ze starszej wersji 15-modułowej.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Rozdziel bazę treści na czytelne, modularne pliki w `lib/features/osk/data/modules/`:
   - `osk_modules_block1_rules_signs.dart` (Moduły `01..08`),
   - `osk_modules_block2_priority_maneuvers.dart` (Moduły `09..14`),
   - `osk_modules_block3_participants_conditions.dart` (Moduły `15..19`),
   - `osk_modules_block4_tech_firstaid_law.dart` (Moduły `20..22`),
   łączone w `OskCourseCurriculumCatalog.allModules` (dokładnie `22` moduły, suma `legalHoursCount == 30`).
2. W `OskCourseRepository` i `OskStudentCourseProgress`:
   - Zaktualizuj `totalModulesCount = 22` (zamiast zahardkodowanego `15`),
   - Dodaj automatyczną migrację w `fromJson`: jeśli wczytany stan miał zaliczone moduły ze starej numeracji, nie wyrzucaj błędu i zachowaj zaliczone `completedSlideIds` oraz czas nauki.
3. Na tym etapie (przed napisaniem treści w Promptach 07–28) zmapuj tymczasowo lub utwórz czyste szkielety 22 modułów o sumie `30h`, aby projekt kompilował się w 100% po tym prompcie!
4. Napisz test jednostkowy `test/features/osk/osk_22_modules_migration_test.dart`.
```

---

### - [ ] PROMPT 06: Przebudowa `OskCourseRoadmapScreen` i `OskStudentTrainingCardScreen` pod 22 moduły w 4 blokach

```text
ZADANIE:
Przebuduj `lib/features/osk/presentation/osk_course_roadmap_screen.dart` oraz `lib/features/osk/presentation/osk_student_training_card_screen.dart`, aby wyświetlały **22 Moduły Wykładowe** pogrupowane w 4 przejrzyste bloki tematyczne zamiast jednej długiej listy 22 kafelków, oraz zaktualizuj liczniki w `OskAdminPortalScreen` / `DesktopSidebar`.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. W `OskCourseRoadmapScreen` podziel Etap 1 na 4 czytelne, zwijalne/rozwijalne sekcje:
   - **Blok I (Moduły 01–08 • 10h):** *Fundamenty PoRD, Hierarchia i Znaki Drogowe*,
   - **Blok II (Moduły 09–14 • 9h):** *Skrzyżowania, Pierwszeństwo, Prędkość, Manewry i Parkowanie*,
   - **Blok III (Moduły 15–19 • 5h):** *Piesi, Rowerzyści, Kolej, Autostrady, Światła i Przyczepy*,
   - **Blok IV (Moduły 20–22 • 6h):** *Budowa Auta, ADAS/EV, Pierwsza Pomoc RKO/AED, Prawo i Egzamin WORD*.
   - Aktywny blok (w którym jest bieżący moduł kursanta) otwiera się automatycznie.
2. W `OskStudentTrainingCardScreen` oraz `OskExamProtocolGenerator`: dynamicznie renderuj wszystkie `OskCourseCurriculumCatalog.allModules.length` (22) modułów z ich rzeczywistymi godzinami (`1h` lub `2h`, suma `30h`).
3. Zaktualizuj testy tych ekranów i uruchom `flutter analyze` oraz `flutter test`.
```

---

### - [ ] PROMPT 07: Moduł 01 (2h) — Podstawowe pojęcia PoRD, drogi, skrzyżowania i hierarchia (10 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 01 (`2h` lekcyjne, min. `10` bogatych slajdów)** w `lib/features/osk/data/modules/osk_modules_block1_rules_signs.dart`, tak aby kursant bez żadnego przygotowania zrozumiał absolutne fundamenty Prawa o ruchu drogowym w Polsce (2026).

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (10 SLAJDÓW + DIAGRAMY + MIKRO-PYTANIA):
1. `Slajd 01`: **Uczestnik ruchu, kierujący, kierowca i pasażer** (`art. 2 PoRD`) — różnica między kierowcą a kierującym (rowerzysta jest kierującym, nie kierowcą!), odpowiedzialność za pasażera w pasach.
2. `Slajd 02`: **Kim jest PIESZY w świetle prawa? (Wielka pułapka!)** — osoba pchająca rower/hulajnogę/motorower/motocykl, dziecko do 10 lat na rowerze pod opieką dorosłego, osoba na wózku inwalidzkim, osoba na UWR (rolki/deskorolka).
3. `Slajd 03`: **Budowa drogi: jezdnia, pas ruchu, pobocze, droga dla pieszych, droga dla rowerów i torowisko** — czy pobocze służy do jazdy? kiedy rower/hulajnoga jedzie po chodniku?
4. `Slajd 04`: **Co JEST skrzyżowaniem, a co NIE jest skrzyżowaniem? (Klucz do odwoływania znaków!)** — połączenie dróg twardych vs droga gruntowa, droga wewnętrzna, strefa zamieszkania, wyjazd z posesji/parkingu/stacji paliw + tabela porównawcza!
5. `Slajd 05`: **Droga twarda vs droga gruntowa** — ponad 20 m nawierzchni twardej przed połączeniem!
6. `Slajd 06`: **Włączanie się do ruchu (`art. 17 PoRD`) — 6 sytuacji z egzaminu WORD** — ruszanie z postoju, wyjazd z posesji/stacji/drogi gruntowej/strefy zamieszkania/strefy ruchu/pobocza/drogi dla rowerów/tramwaj z zajezdni i pętli!
7. `Slajd 07`: **Ruch prawostronny (`art. 16 PoRD`)** — obowiązek jazdy możliwie blisko prawej krawędzi jezdni (dlaczego na 2-pasmówce poza miastem nie wolno jechać lewym pasem? „szeryf lewego pasa”!).
8. `Slajd 08`: **Zasada ostrożności, szczególnej ostrożności i ograniczonego zaufania (`art. 3 i 4 PoRD`)** — kiedy musisz przejść ze zwykłej ostrożności na szczególną ostrożność i ograniczone zaufanie (dzieci, seniorzy, nietrzeźwi, auto L, zachowanie innych).
9. `Slajd 09`: **4-stopniowa hierarchia ważności na drodze (`art. 5 PoRD`)** — z diagramem `'road_hierarchy_pyramid'` i konkretnymi przykładami konfliktów (zielone światło vs znak `B-20 STOP`!).
10. `Slajd 10`: **Podsumowanie Modułu 01 i Checklista Złotych Zasad przed Modułem 02**.

Każdy slajd musi mieć `legalBasisPl`, `mnemonicTipPl`, `practicalExamplePl`, `wordTrapWarningPl`, odpowiednie `relatedSignCodes` oraz min. 6 z 10 slajdów musi mieć `inlineCheck`. Dopisz/zaktualizuj test treści Modułu 01.
```

---

### - [ ] PROMPT 08: Moduł 02 (1h) — Obszar zabudowany, Strefa zamieszkania, Strefa ruchu i Droga wewnętrzna (10 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 02 (`1h` lekcyjna, `10` bogatych slajdów)** w `osk_modules_block1_rules_signs.dart`, całkowicie wyjaśniającą 4 strefy ruchu w Polsce, na których kursanci masowo tracą punkty.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (10 SLAJDÓW):
1. `Slajd 01`: **Obszar zabudowany (`D-42` / `D-43`) — prędkość 50 km/h 24/7** (historia zniesienia 60 km/h w nocy, kiedy znak `B-33` podnosi lub obniża limit na wjeździe).
2. `Slajd 02`: **Zakazy specjalne w obszarze zabudowanym** — zakaz klaksonu (`art. 29`), zakaz postoju z pracującym silnikiem >1 min (`art. 60`), zakaz wyprzedzania na niektórych skrzyżowaniach vs wyjątki, parkowanie przy lewej krawędzi na drodze o małym ruchu.
3. `Slajd 03`: **Pułapka `D-42` vs `E-17a` (zielona tablica z nazwą miejscowości)** — co zmienia biała tablica z budynkami, a czego NIE zmienia zielona tablica miejscowości! (Tabela porównawcza).
4. `Slajd 04`: **Strefa zamieszkania (`D-40` / `D-41`) — 5 żelaznych zasad** — max `20 km/h`, bezwzględne pierwszeństwo pieszego na całej szerokości drogi, dzieci `<7 lat` bez opieki.
5. `Slajd 05`: **Parkowanie i progi zwalniające w strefie zamieszkania** — parkowanie WYŁĄCZNIE w wyznaczonych miejscach (nawet gdy brak znaku `B-36`!), progi bez `A-11a`, skrzyżowania równorzędne.
6. `Slajd 06`: **Strefa ruchu (`D-52` / `D-53`) — po co powstała i co w niej obowiązuje?** — wszystkie przepisy PoRD (pasy, telefon, trzeźwość, pierwszeństwo, mandaty) na parkingach galerii i osiedli.
7. `Slajd 07`: **Zwykła droga wewnętrzna (znak `D-46` / `D-47` bez `D-52`)** — jakie przepisy obowiązują na prywatnym parkingu bez `D-52` (znaki drogowe + unikanie zagrożenia bezpieczeństwa).
8. `Slajd 08`: **Wyjazd z `D-41`, `D-47`, `D-53` — zawsze włączenie się do ruchu!** — kolejność ustępowania pieszym, rowerzystom i pojazdom na drodze publicznej.
9. `Slajd 09`: **Wielka Tabela Porównawcza 4 Stref (`D-42`, `D-40`, `D-52`, `D-46`)** — prędkość, pierwszeństwo pieszych, parkowanie, mandaty, włączanie się do ruchu przy wyjeździe.
10. `Slajd 10`: **Najczęstsze scenariusze WORD ze stref ruchu i zamieszkania**.
```

---

### - [ ] PROMPT 09: Moduł 03 (2h) — Kierujący ruchem (Policjant) i Sygnalizacja świetlna `S-1..S-7` (11 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 03 (`2h` lekcyjne, `11` slajdów)** w `osk_modules_block1_rules_signs.dart`, poświęconą kierującym ruchem oraz wszystkim typom sygnalizacji świetlnej w Polsce.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (11 SLAJDÓW):
1. `Slajd 01`: **Kto ma prawo kierować ruchem w Polsce? (`art. 6 PoRD`)** — Policjant, ŻW, Straż Graniczna, Straż Miejska/Gminna, pracownik robót drogowych, osoba nadzorująca przejście dzieci („Stopek” / Agatka), kierowca autobusu szkolnego, strażak/ratownik!
2. `Slajd 02`: **6 Postaw Policjanta na skrzyżowaniu (z diagramem `'police_gestures_6'`)** — przód i tył = ZAKAZ WJAZDU (jak czerwone), bok = ZEZWOLENIE NA WJAZD (jak zielone), ręka podniesiona do góry = UWAGA/ZMIANA (jak żółte), przywołanie konkretnego pojazdu ręką.
3. `Slajd 03`: **Skręt w lewo i ruch tramwajów przy kierowaniu ruchem przez policjanta** — czy policjant w boku zezwala na skręt w lewo przed jadącym z naprzeciwka? (Nadal obowiązuje ustąpienie pojazdowi jadącemu z naprzeciwka prosto/w prawo!).
4. `Slajd 04`: **Sygnalizator ogólny `S-1` — znaczenie wszystkich 4 kombinacji świateł** — zielone, żółte (kiedy wolno przejechać: tylko gdy zatrzymanie wymagałoby gwałtownego hamowania!), czerwone, **czerwone + żółte jednocześnie (ZAKAZ ruszania przed zielonym!)**.
5. `Slajd 05`: **Sygnalizator `S-2` z zieloną strzałką warunkową — 3 bezwzględne warunki!** — 1. Zatrzymanie się przed sygnalizatorem/linią `P-14` (nawet gdy pusto!), 2. Ustąpienie pieszym i rowerzystom, 3. Ustąpienie pojazdom na kierunku kolizyjnym (w tym zakaz blokowania pasa! + kiedy strzałka zezwala na zawracanie!).
6. `Slajd 06`: **Sygnalizator kierunkowy `S-3` — gwarancja bezkolizyjności** — kiedy pali się `S-3`, masz ruch bezkolizyjny z innymi pojazdami i pieszymi, ALE uwaga: na `S-3` w lewo NIE wolno zawracać, jeśli strzałka pokazuje tylko w lewo (dopiero `S-3` w lewo i w dół na zawracanie pozwala zawracać!).
7. `Slajd 07`: **Porównanie `S-1`, `S-2`, `S-3` (Wielka Tabela Egzaminacyjna)** — zatrzymanie, kolizyjność, możliwość zawracania!
8. `Slajd 08`: **Sygnalizatory dla pasów ruchu (`S-4` zielona strzałka / `S-7` czerwony krzyż X) i odwracanie kierunku pasa**.
9. `Slajd 09`: **Sygnalizatory dla pieszych (`S-5`), rowerzystów (`S-6`) i wspólne** — znaczenie migającego zielonego światła dla pieszego/rowerzysty (nie wchodź, a jeśli już jesteś na przejściu — dokończ!).
10. `Slajd 10`: **Sygnalizacja dla tramwajów (`SB` – pionowa kreska = jedź, pozioma = stój) i sygnał czerwony na przejeździe kolejowym**.
11. `Slajd 11`: **Awaria sygnalizacji / migające światło żółte** — natychmiastowy powrót do znaków pierwszeństwa `D-1 / A-7 / B-20`, a przy całkowitym wygaszeniu -> reguła prawej ręki!
```

---

### - [ ] PROMPT 10: Moduł 04 (1h) — Znaki ostrzegawcze `A-1..A-34` (10 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 04 (`1h` lekcyjna, `10` slajdów)** w `osk_modules_block1_rules_signs.dart` w pełni omawiającą wszystkie znaki ostrzegawcze `A-1..A-34` wraz z oficjalnymi tarczami SVG.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (10 SLAJDÓW):
1. `Slajd 01`: **Zasady ustawiania znaków ostrzegawczych (Diagram `'warning_sign_distances'`)** — drogi z dopuszczalną prędkością `>60 km/h` (`150–300 m`) vs pozostałe drogi (`do 100 m`), wyjątek `A-7` (`do 50 m` w mieście, `do 25 m` w strefie/drodze).
2. `Slajd 02`: **Tabliczki odległościowe `T-1`, `T-2`, `T-3`** — różnica między dokładną odległością do miejsca (`T-1`: „za 400 m”) a długością odcinka niebezpiecznego (`T-2`: strzałki „przez 2 km”!).
3. `Slajd 03`: **Niebezpieczne zakręty (`A-1`, `A-2`, `A-3`, `A-4`) i zakaz wyprzedzania na zakręcie** — który znak oznacza 1 zakręt, a który 2 lub więcej + w którą stronę idzie pierwszy zakręt.
4. `Slajd 04`: **Skrzyżowania z ostrzeżeniem (`A-5`, `A-6a`, `A-6b`, `A-6c`, `A-6d`, `A-6e`)** — dlaczego `A-6a/b/c` umieszczone przed skrzyżowaniem NIE dają pierwszeństwa tak jak `D-1`, ale informują że to my jesteśmy na drodze z pierwszeństwem poza obszarem zabudowanym, a `A-6d/e` to wlot drogi jednokierunkowej!
5. `Slajd 05`: **Ustąp pierwszeństwa (`A-7`) i Ruch okrężny (`A-8`)** — `A-7` jedyny trójkąt odwrócony wierzchołkiem w dół, ustawiany z prawej strony, bez obowiązku bezwzględnego zatrzymania gdy droga wolna.
6. `Slajd 06`: **Przejazdy kolejowe i tramwajowe (`A-9`, `A-10`, `A-21`)** — szlaban/płotek (`A-9` przejazd z zaporami) vs lokomotywa (`A-10` przejazd bez zapór!) vs tramwaj (`A-21`).
7. `Slajd 07`: **Nierówności, progi, zwężenia i pobocze (`A-11`, `A-11a`, `A-12a/b/c`, `A-13`, `A-31`)**.
8. `Slajd 08`: **Roboty, śliska jezdnia, kamienie i wiatr (`A-14`, `A-15`, `A-26`, `A-27`, `A-28`, `A-30` z tabliczkami!)** — żółte tło dla znaków tymczasowych przy robotach drogowych.
9. `Slajd 09`: **Piesi, dzieci, rowerzyści i zwierzęta (`A-16`, `A-17`, `A-18a`, `A-18b`, `A-24`)** — `A-16` ostrzega przed przejściem (nie jest samym przejściem `D-6`!), `A-18b` zwierzęta dzikie (zderzenie z sarną/dzikiem – hamować, nie uciekać na przeciwny pas ani w drzewo!).
10. `Slajd 10`: **Spadki/wzniesienia (`A-22`, `A-23` z `%` – 10% = 10 m na 100 m!) i sygnalizacja (`A-29`)**.
```

---

### - [ ] PROMPT 11: Moduł 05 (1h) — Znaki zakazu `B-1..B-44` cz. 1 (10 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 05 (`1h` lekcyjna, `10` slajdów)** w `osk_modules_block1_rules_signs.dart` obejmującą pierwszą połowę znaków zakazu (`B-1`..`B-32`).

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (10 SLAJDÓW):
1. `Slajd 01`: **`B-1` (Zakaz ruchu w obu kierunkach) vs `B-2` (Zakaz wjazdu)** — w czym się różnią (na `B-2` z drugiej strony ktoś wyjeżdża – ulica jednokierunkowa; za `B-1` ruch jest zamknięty w obu kierunkach!).
2. `Slajd 02`: **Zakazy dla konkretnych pojazdów (`B-3`, `B-3a`, `B-4`, `B-5`, `B-6`, `B-7`, `B-8`, `B-9`, `B-10`, `B-11`)** — uwaga na pułapkę `B-3` (zakaz wjazdu pojazdów silnikowych z wyjątkiem motocykli jednośladowych!) vs `B-4` (zakaz motocykli).
3. `Slajd 03`: **Ładunki niebezpieczne i ochrona wód (`B-13`, `B-13a`, `B-14`)** — dokładnie który symbol oznacza wybuchowe, a który skażające wodę.
4. `Slajd 04`: **Masy i wymiary pojazdów (`B-15` szerokość, `B-16` wysokość, `B-17` długość, `B-18` masa rzeczywista całkowita, `B-19` nacisk na oś)** — gigantyczna pułapka WORD: `B-18` dotyczy **rzeczywistej masy całkowitej (RMC)**, a nie dopuszczalnej masy całkowitej (DMC)!
5. `Slajd 05`: **Znak `B-20 STOP` (ośmiokąt) — 3 żelazne reguły zatrzymania** — bezwzględne zatrzymanie kół do zera (`0 km/h`), miejsce zatrzymania (1. linia `P-12`, 2. miejsce przed skrzyżowaniem z dobrą widocznością, nigdy 10 m za linią!).
6. `Slajd 06`: **Zakaz skrętu `B-21` / `B-22` vs Zakaz zawracania `B-23` / `B-24`** — dlaczego `B-21` zakazuje także zawracania, a `B-23` NIE zakazuje skrętu w lewo! (Tabela porównawcza + mnemotechnika!).
7. `Slajd 07`: **Zakaz wyprzedzania `B-25` i `B-26` — kogo dokładnie dotyczy?** — `B-25` zabrania kierującemu pojazdem silnikowym wyprzedzania pojazdów silnikowych **WIELOŚLADOWYCH** (czyli wolno wyprzedzić motocykl jednośladowy i rower, o ile zmieścisz się bezpiecznie!). `B-26` zakazuje wyprzedzania tylko ciężarówkom `>3,5 t`.
8. `Slajd 08`: **Znaki odwołujące zakazy wyprzedzania (`B-27`, `B-28`) oraz koniec wszystkich zakazów (`B-42`)**.
9. `Slajd 09`: **Zakaz używania sygnałów dźwiękowych (`B-29`), pierwszeństwo dla nadjeżdżających z przeciwka (`B-31` czerwona/czarna strzałka!) vs `D-5`**.
10. `Slajd 10`: **Zatrzymywanie do kontroli (`B-32` – Stój: Kontrola celna / Granica / Opłata) i zakaz wjazdu z łańcuchami**.
```

---

### - [ ] PROMPT 12: Moduł 06 (1h) — Znaki zakazu `B` cz. 2 i Reguły Odwoływania Zakazów (10 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 06 (`1h` lekcyjna, `10` slajdów)** w `osk_modules_block1_rules_signs.dart`, rozwiązującą raz na zawsze dwa najtrudniejsze zagadnienia ze znaków `B`: zatrzymanie/postój oraz odwoływanie zakazów przez skrzyżowanie.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (10 SLAJDÓW):
1. `Slajd 01`: **Ograniczenie prędkości `B-33` i podnoszenie limitu w mieście (np. `B-33 70` w zabudowanym)** — od kiedy obowiązuje (od miejsca ustawienia znaku!) i kiedy się kończy.
2. `Slajd 02`: **Strefa ograniczonej prędkości (`B-43` / `B-44` np. Tempo 30)** — różnica względem `B-33`: strefy `B-43` NIE odwołuje żadne skrzyżowanie wewnątrz strefy, tylko znak `B-44`!
3. `Slajd 03`: **`B-35` (Zakaz postoju) vs `B-36` (Zakaz zatrzymywania się)** — definicja zatrzymania (do `1 min` nie wynikające z warunków ruchu) vs postoju (`> 1 min`). Czy `B-35/B-36` dotyczy chodnika i pobocza? TAK — dotyczy tej strony drogi, po której stoi (jezdni, pobocza i chodnika!), chyba że pod znakiem jest tabliczka!
4. `Slajd 04`: **Tabliczki `T-25a`, `T-25b`, `T-25c` i `T-26`** — strzałka w górę (początek), dwie strzałki góra-dół (kontynuacja), strzałka w dół (koniec zakazu!), strzałka w bok (`T-26` po stronie placu).
5. `Slajd 05`: **Zakaz postoju w dni nieparzyste (`B-37`) i parzyste (`B-38`)** — w jakich godzinach nie obowiązuje (od `21:00` do `24:00` na przeparkowanie!) + strefa ograniczonego postoju `B-39` / `B-40`.
6. `Slajd 06`: **Zasada ogólna odwoływania zakazów (Diagram `'prohibition_cancel_intersection'`)** — po której stronie drogi obowiązują `B-25`, `B-26`, `B-29`, `B-33`, `B-35`, `B-36`, `B-37`, `B-38` i dlaczego skrzyżowanie je odwołuje.
7. `Slajd 07`: **Kiedy skrzyżowanie NIE odwołuje zakazu? (5 Pułapek WORD!)** — 1. Strefy `B-39`, `B-43`, `D-40`, `D-42`; 2. Znak `B-33` pod tarczą `D-42` lub `E-17a` (obowiązuje na całym obszarze zabudowanym/miejscowości aż do wyjazdu!); 3. Połączenie z drogą gruntową / wewnętrzną / posesją; 4. Skrzyżowanie na jezdni dwukierunkowej bez wlotu z naszej strony (droga tylko z lewej nie przerywa zakazu na drodze z jezdnią rozdzieloną? Uwaga: rozpisz dokładnie przypadek drogi dwujezdniowej z pasem rozdziału!).
8. `Slajd 08`: **Zakazy umieszczone razem ze znakiem `D-42` na jednym słupku** — klasyczna pułapka z testów WORD (`D-42 + B-33 40` oznacza `40 km/h` w całym mieście, nie tylko do pierwszego skrzyżowania!).
9. `Slajd 09`: **Znaki `B-34` (koniec ograniczenia prędkości), `B-41` (koniec zakazu wyprzedzania przez ciężarówki), `B-42` (koniec zakazów)**.
10. `Slajd 10`: **Wielki Check-List Znaków B + 2 mikro-pytania podsumowujące**.
```

---

### - [ ] PROMPT 13: Moduł 07 (1h) — Znaki nakazu `C-1..C-19` i Znaki informacyjne `D-1..D-53` (11 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 07 (`1h` lekcyjna, `11` slajdów)** w `osk_modules_block1_rules_signs.dart` w pełni omawiającą znaki nakazu `C` oraz znaki informacyjne `D`.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (11 SLAJDÓW):
1. `Slajd 01`: **Znaki nakazu kierunku jazdy (`C-1`..`C-11`)** — różnica między `C-1` (przed skrzyżowaniem) a `C-2` (na skrzyżowaniu/wlot), czy `C-5` (nakaz jazdy prosto) pozwala zawrócić? NIE!
2. `Slajd 02`: **Ruch okrężny `C-12` oraz nakaz omijania przeszkody (`C-9`, `C-10`, `C-11`)** — czy przy wjeździe na `C-12` włącza się lewy kierunkowskaz? (NIE – włączasz prawy dopiero przy zjeździe z ronda!).
3. `Slajd 03`: **Droga dla rowerów (`C-13`), droga dla pieszych (`C-16`) oraz `C-13/16` (kreska pozioma vs pionowa!)** — przy kresce poziomej ruch wspólny i pieszy ma pierwszeństwo, przy kresce pionowej osobne pasy i każdy trzyma się swojej strony!
4. `Slajd 04`: **Prędkość minimalna (`C-14`), łańcuchy przeciwśniegowe (`C-18`) oraz nakaz jazdy dla pojazdów z towarami niebezpiecznymi (`C-17`)**.
5. `Slajd 05`: **Droga z pierwszeństwem (`D-1` i `D-2`) + Tabliczki `T-6a` / `T-6b`** — dlaczego na `D-1` wlot z drogi podporządkowanej może być oznaczony na tabliczkach różnej grubości i kiedy na drodze z pierwszeństwem musisz włączyć kierunkowskaz (zawsze gdy opuszczasz drogę główną na łamanym pierwszeństwie!).
6. `Slajd 06`: **Droga jednokierunkowa (`D-3`) i Droga bez przejazdu (`D-4a/b`)** — co wolno na `D-3` (parkowanie po lewej stronie w zabudowanym i poza nim, zakaz zawracania, jak ustawić się do skrętu w lewo – przy lewej krawędzi!).
7. `Slajd 07`: **Przejście dla pieszych (`D-6`), przejazd dla rowerzystów (`D-6a`) i łączone (`D-6b`)** — obowiązek ustąpienia pieszemu wchodzącemu na `D-6` vs zakaz wyprzedzania na i bezpośrednio przed przejściem (`D-6` / `D-6b`).
8. `Slajd 08`: **Przystanki (`D-15`, `D-16`, `D-17`), Parkingi (`D-18`, `D-18a`, `D-18b`, `P+R`), TAXI (`D-19/20`)**.
9. `Slajd 09`: **Pasy ruchu (`D-11`, `D-12` BUS, `D-13`, `D-14` koniec pasa ruchu!)** — kto oprócz autobusów może jechać buspasem (pojazdy elektryczne EV do ustawowego terminu, TAXI jeśli dopisane, motocykle jeśli dopisane na tabliczkach), kiedy na `D-14` działa jazda na suwak.
10. `Slajd 10`: **Autostrada (`D-9`/`D-10`) vs Droga ekspresowa (`D-7`/`D-8`)** — główne różnice prawne i techniczne (prędkość `140` vs `120/100`, pojazdy wolnobieżne/ciągniki/rowery, brak skrzyżowań).
11. `Slajd 11`: **Tunel (`D-37`/`D-38`), Strefa płatnego parkowania (`D-44`/`D-45`), Zmiana organizacji ruchu (`D-48`/`D-49` pobór opłat)**.
```

---

### - [ ] PROMPT 14: Moduł 08 (1h) — Znaki kierunku (`E`), uzupełniające (`F`), dodatkowe (`G`), tabliczki (`T`) i znaki poziome (`P`) (11 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 08 (`1h` lekcyjna, `11` slajdów)** w `osk_modules_block1_rules_signs.dart`, aby kursant bezbłędnie odróżniał znaki `E`, `F`, `G`, `T` i `P`.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (11 SLAJDÓW):
1. `Slajd 01`: **Kolory tablic kierunkowych (`E-1..E-22`)** — niebieskie (autostrady), zielone (drogi krajowe/ekspresowe), białe (drogi lokalne/dzielnice), żółte (objazdy tymczasowe!), brązowe (szlaki turystyczne).
2. `Slajd 02`: **Znaki uzupełniające (`F-1..F-22`) — kierunki na pasach (`F-10`, `F-11`) i organizacja ruchu (`F-15`, `F-18`, `F-21`)** — dlaczego ze skrajnego lewego pasa ze strzałką w lewo (`F-10` + `P-8b`) wolno też zawrócić, chyba że stoi znak `B-23` lub sygnalizator `S-3` w lewo!
3. `Slajd 03`: **Znaki dodatkowe przed przejazdami kolejowymi (`G-1a/b/c/d/e/f`, `G-2`, `G-3`, `G-4`)** — słupek z 3 kreskami (`~300 m`), z 2 kreskami (`~200 m`), z 1 kreską (`~100 m`) + po której stronie jezdni pochylone są paski!
4. `Slajd 04`: **Najważniejsze Tabliczki do znaków (`T-1..T-34`)** — `T-6a..d` (łamane pierwszeństwo), `T-24` (odholowanie na koszt właściciela!), `T-27` („Agatka”), `T-29` (osoba niepełnosprawna), `T-30` (9 sposobów parkowania na chodniku!).
5. `Slajd 05`: **Linie wzdłużne (`P-1` przerywana, `P-2` pojedyncza ciągła, `P-3` jednostronnie przekraczalna, `P-4` podwójna ciągła)** — kiedy wolno przekroczyć `P-3`, a czego absolutnie nie wolno przy `P-4` (nawet skręcając w lewo na posesję!).
6. `Slajd 06`: **Linie krawędziowe (`P-7a`, `P-7b`) i pasy wyłączone z ruchu (`P-21`)** — czy na `P-21` (powierzchnia wyłączona z ruchu) wolno się zatrzymać na 10 sekund albo po niej przejechać? NIGDY!
7. `Slajd 07`: **Strzałki kierunkowe (`P-8a..i`) i naprowadzające (`P-9a/b`)** — kiedy strzałka nakazuje opuszczenie pasa i zakaz wjazdu z pasa do skrętu w inną stronę.
8. `Slajd 08`: **Linie zatrzymania (`P-12 STOP`, `P-13 trójkąty warunkowe`, `P-14 linia warunkowa przed sygnalizatorem`)** — dokładna różnica w zachowaniu kierowcy!
9. `Slajd 09`: **Przejścia (`P-10`), przejazdy rowerowe (`P-11`), przystanki (`P-17`), stanowiska postojowe (`P-18..P-20` koperta!) i progi (`P-25`)**.
10. `Slajd 10`: **Żółte znaki poziome tymczasowe (roboty drogowe)** — zawsze nadrzędne nad białymi znakami poziomymi!
11. `Slajd 11`: **Podsumowanie Bloku I (Przepisy i Znaki) + Praktyczny Check przed Blokiem II**.
```

---

### - [ ] PROMPT 15: Moduł 09 (2h) — Pierwszeństwo na skrzyżowaniach cz. 1: Równorzędne i reguły bazowe (11 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 09 (`2h` lekcyjne, `11` slajdów)** w `lib/features/osk/data/modules/osk_modules_block2_priority_maneuvers.dart`, poświęconą fundamentom pierwszeństwa na skrzyżowaniach.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (11 SLAJDÓW):
1. `Slajd 01`: **Złota Reguła Prawej Ręki (`art. 25 ust. 1 PoRD`)** — kiedy dokładnie działa (skrzyżowania równorzędne `A-5`, brak znaków, dwa pojazdy na równorzędnych wlotach przy znakach `T-6a`/`T-6c`, wyłączona/migająca żółto sygnalizacja bez znaków).
2. `Slajd 02`: **Skręt w lewo na skrzyżowaniu równorzędnym i ze znakami** — ustępujesz: 1. Jadącym z prawej, 2. Jadącym z naprzeciwka na wprost, 3. Jadącym z naprzeciwka skręcającym w swoje prawo!
3. `Slajd 03`: **Skręt w prawo i w lewo względem pieszych i rowerzystów (`art. 26 i 27 PoRD`)** — skręcając w drogę poprzeczną ZAWSZE ustępujesz pieszemu przechodzącemu przez tę drogę poprzeczną (nawet jeśli nie ma tam namalowanej zebry!) oraz rowerzyście jadącemu na wprost po pasie/drodze dla rowerów!
4. `Slajd 04`: **Tramwaj na skrzyżowaniu równorzędnym (`art. 25 ust. 2`)** — pojazd szynowy ma pierwszeństwo przed wszystkimi pojazdami kołowymi **BEZ WZGLĘDU NA KIERUNEK, Z KTÓREGO NADJEŻDŻA** (nawet gdy tramwaj skręca w lewo, a Ty jedziesz prosto z jego prawej strony!).
5. `Slajd 05`: **Kiedy tramwaj TRACI pierwszeństwo? (4 wyjątki z WORD!)** — 1. Gdy wyjeżdża z zajezdni lub pętli (`art. 17`), 2. Gdy ma znak `A-7` lub `B-20`, 3. Gdy ma czerwone światło `SB` (pozioma kreska), 4. Gdy jest na drodze podporządkowanej.
6. `Slajd 06`: **Zakaz wjazdu na skrzyżowanie bez możliwości zjazdu (`art. 25 ust. 4 PoRD`)** — nawet mając zielone światło `S-1`, NIE WOLNO wjechać na skrzyżowanie, jeśli na wylocie stoją auta i zablokujesz ruch poprzeczny!
7. `Slajd 07`: **Skrzyżowanie 4 pojazdów równorzędnych (Pat drogowy – metoda „uprzejmości i kontaktu wzrokowego”)**.
8. `Slajd 08`: **Ruch po drodze z pierwszeństwem przy włączaniu się do ruchu z bramy/stacji/drogi gruntowej**.
9. `Slajd 09`: **Skrzyżowanie bezkolizyjne i przejazd na wprost dwóch pojazdów skręcających w lewo („bezkolizyjnie przed sobą” vs „za sobą” na dużych skrzyżowaniach)**.
10. `Slajd 10`: **Użycie kierunkowskazu przed i na skrzyżowaniu (`art. 22 ust. 5`)** — zawczasu i wyraźnie, wyłączenie zaraz po zakończeniu manewru.
11. `Slajd 11`: **Praktyczny Algorytm 4 Pytań Kursanta przed każdym skrzyżowaniem w mieście**.
```

---

### - [ ] PROMPT 16: Moduł 10 (2h) — Pierwszeństwo cz. 2: Łamane pierwszeństwo `T-6a/c`, `STOP` i Ronda (11 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 10 (`2h` lekcyjne, `11` slajdów)** w `osk_modules_block2_priority_maneuvers.dart` poświęconą najtrudniejszym skrzyżowaniom egzaminacyjnym w Polsce.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (11 SLAJDÓW):
1. `Slajd 01`: **Jak czytać tabliczkę `T-6a` i `T-6c` (Diagram `'broken_priority_t6'`)** — gruba linia = droga z pierwszeństwem (niezależnie od tego, czy zakręca w lewo czy w prawo!), cienkie linie = drogi podporządkowane, dół tabliczki = wlot, z którego nadjeżdżasz.
2. `Slajd 02`: **Pułapka #1: Dwóch kierujących na grubej linii (drodze głównej)** — jak ustalić, kto jedzie pierwszy? (Stosujemy między nimi regułę prawej ręki!).
3. `Slajd 03`: **Pułapka #2: Dwóch kierujących na cienkich liniach (drogach podporządkowanych)** — oba pojazdy z podporządkowanej po puszczeniu głównej rozstrzygają między sobą znowu regułą prawej ręki i skrętu w lewo!
4. `Slajd 04`: **Kierunkowskazy na łamanym pierwszeństwie (klasyczny błąd na egzaminie praktycznym!)** — jedziesz zgodnie z grubą linią, która skręca w lewo = WŁĄCZASZ lewy kierunkowskaz (zmieniasz kierunek jazdy!); jedziesz prosto, opuszczając grubą linię = NIE włączasz kierunkowskazu!
5. `Slajd 05`: **Rondo klasyczne (`C-12` + `A-7`) — diagram `'roundabout_types'`** — ustępujesz pojazdom już znajdującym się na rondzie; gdy wjeżdżasz = brak lewego kierunkowskazu; gdy zjeżdżasz = ZAWSZE prawy kierunkowskaz zaraz po minięciu poprzedniego zjazdu!
6. `Slajd 06`: **Rondo bez znaku `A-7` (Rondo Równorzędne!)** — wjeżdżający z prawej strony ma pierwszeństwo przed jadącym już po rondzie!
7. `Slajd 07`: **Rondo z sygnalizacją świetlną oraz Rondo Turbinowe (pasy wyznaczone przed wjazdem!)** — na rondzie turbinowym nie zmienia się pasa w trakcie jazdy po rondzie, trzeba wybrać pas PRZED wjazdem!
8. `Slajd 08`: **Tramwaj na rondzie (`C-12` + `A-7`)** — wielka pułapka WORD: tramwaj WJEŻDŻAJĄCY na rondo przed znakiem `A-7` musi ustąpić samochodom na rondzie, ale tramwaj ZJEŻDŻAJĄCY z ronda przecina pasy i **MA PIERWSZEŃSTWO** przed autami zjeżdżającymi lub jadącymi po rondzie!
9. `Slajd 09`: **Rondo wielopasmowe (2 pasy) — którym pasem jechać na wprost, w lewo i zawrócić?** — zajmowanie pasów i zmiana pasa przed zjazdem.
10. `Slajd 10`: **`B-20 STOP` + `A-7` — kiedy musisz stanąć do zera, a kiedy toczysz się powoli**.
11. `Slajd 11`: **5 Najtrudniejszych Skrzyżowań z Egzaminów WORD (Analiza krok po kroku)**.
```

---

### - [ ] PROMPT 17: Moduł 11 (1h) — Prędkość dopuszczalna, prędkość bezpieczna i odstęp (10 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 11 (`1h` lekcyjna, `10` slajdów)** w `osk_modules_block2_priority_maneuvers.dart` o limitach prędkości w Polsce (2026), bezpiecznym odstępie i fizyce hamowania.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (10 SLAJDÓW):
1. `Slajd 01`: **Prędkość bezpieczna vs prędkość dopuszczalna (`art. 19 PoRD`)** — dlaczego wolno dostać mandat za jazdę `50 km/h` na limicie `50 km/h` (gęsta mgła, lód, dzieci przy drodze), oraz zakaz jazdy utrudniającej ruch (zbyt wolnej bez uzasadnienia!).
2. `Slajd 02`: **Limity dla samochodów osobowych, motocykli i ciężarowych do 3,5 t (`art. 20 PoRD`)** — `20 km/h` (strefa zamieszkania), `50 km/h` (zabudowany 24h), `90 km/h` (poza zabudowanym 1-jezdniowa), `100 km/h` (poza zabudowanym 2-jezdniowa min. 2 pasy / ekspresowa 1-jezdniowa), `120 km/h` (ekspresowa 2-jezdniowa), `140 km/h` (autostrada).
3. `Slajd 03`: **Limity dla samochodów z przyczepą (KAŻDĄ, nawet lekką 750 kg!), ciężarowych >3,5 t i autobusów** — zabudowany `50`, poza zabudowanym 1-jezdniowa `70`, 2-jezdniowa/ekspresowa/autostrada **`80 km/h`** (wyjątek: specjalny autobus Tempo 100 = `100 km/h` na S i A!).
4. `Slajd 04`: **Limity szczególne:** ciągnik rolniczy (`30 km/h`), pojazd wolnobieżny (`25 km/h`), holowanie (`30 / 60 km/h`), hulajnoga/UTO (`20 km/h`), czterokołowiec lekki (`45 km/h`), dziecko lub osoba z niepełnosprawnością w strefie.
5. `Slajd 05`: **Kiedy znaki `B-33` podnoszą limit w obszarze zabudowanym vs poza nim** — i dlaczego przy przekroczeniu `+50 km/h` w obszarze zabudowanym tracisz prawo jazdy na 3 miesiące.
6. `Slajd 06`: **Obowiązkowy minimalny odstęp na autostradzie i drodze ekspresowej (`art. 19 ust. 3a PoRD`)** — połowa aktualnej prędkości w metrach (`140 km/h -> min. 70 m`, `120 km/h -> min. 60 m`, `100 km/h -> min. 50 m`), z wyjątkiem manewru wyprzedzania!
7. `Slajd 07`: **Droga zatrzymania = Droga Reakcji + Droga Hamowania (Diagram `'braking_reaction_components'`)** — dlaczego dwukrotny wzrost prędkości (`50 -> 100 km/h`) wydłuża drogę hamowania aż **CZTEROKROTNIE** ($v^2$)!
8. `Slajd 08`: **Czas reakcji kierowcy (`0,8–1,0 s`) a telefon w dłoni (`>2,0 s` = `55 m` na ślepo przy `100 km/h`!)**.
9. `Slajd 09`: **Jazda po łuku (siła odśrodkowa) — kiedy hamować przed zakrętem, a kiedy przyspieszać**.
10. `Slajd 10`: **Wielka Tabela Limitów Prędkości 2026 do szybkiej powtórki**.
```

---

### - [ ] PROMPT 18: Moduł 12 (2h) — Wyprzedzanie (`art. 24 PoRD`) — Kompletna doktryna egzaminacyjna (11 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 12 (`2h` lekcyjne, `11` slajdów)** w `osk_modules_block2_priority_maneuvers.dart` poświęconą wyłącznie wyprzedzaniu — manewrowi obwarowanemu największą liczbą zakazów i pułapek na egzaminie WORD.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (11 SLAJDÓW):
1. `Slajd 01`: **5 obowiązków PRZED rozpoczęciem wyprzedzania (`art. 24 ust. 1`)** — dobra widoczność, czy nikt za Tobą nie zaczął wyprzedzać (martwe pole!), czy pojazd przed Tobą nie włączył lewego kierunkowskazu, bezpieczny odstęp (min. `1 m` od roweru/hulajnogi/kolumny pieszych!).
2. `Slajd 02`: **Z której strony wyprzedzamy? Wyjątek 1: Pojazd sygnalizujący skręt w lewo!** — taki pojazd wolno (a nawet trzeba!) wyprzedzić z prawej strony, jeśli jest bezpieczne miejsce.
3. `Slajd 03`: **Wyjątek 2: Wyprzedzanie z prawej strony na jezdniach o wielu pasach (Diagram `'overtaking_right_side'`)** — w obszarze zabudowanym wystarczą **2 pasy** wyznaczone w tym samym kierunku, poza obszarem zabudowanym muszą być co najmniej **3 pasy** (lub na jezdni jednokierunkowej 2 pasy? UWAGA: sprawdź dokładnie `art. 24 ust. 10` PoRD: na odcinku drogi z wyznaczonymi pasami ruchu: na jezdni jednokierunkowej lub na jezdni dwukierunkowej, jeżeli co najmniej 2 pasy w obszarze zabudowanym albo 3 pasy poza obszarem zabudowanym przeznaczone są do jazdy w tym samym kierunku!).
4. `Slajd 04`: **Wyjątek 3: Tramwaj wyprzedza się z prawej strony!** — chyba że tory biegną tak blisko prawej krawędzi lub jest to jezdnia jednokierunkowa.
5. `Slajd 05`: **Kiedy ZABRANA się wyprzedzania z prawej strony (`art. 24 ust. 11`)?** — przy zbliżaniu się do wierzchołka wzniesienia, na zakręcie oznaczonym znakami ostrzegawczymi, na skrzyżowaniu (poza rondem i kierowanym ruchem!).
6. `Slajd 06`: **Gdzie obowiązuje całkowity zakaz wyprzedzania? (`art. 24 ust. 7`)** — przed wierzchołkiem wzniesienia (chyba że jezdnia jednokierunkowa lub 2 pasy w tym kierunku i nie wjeżdżasz na pas przeciwny!), na zakręcie z `A-1..A-4`, na skrzyżowaniu (z 3 wyjątkami!).
7. `Slajd 07`: **3 wyjątki pozwalające wyprzedzać na skrzyżowaniu** — 1. Rondo (`C-12`), 2. Skrzyżowanie o ruchu kierowanym (działająca sygnalizacja lub policjant!), 3. Wyprzedzanie pojazdu sygnalizującego skręt w lewo (z prawej) lub rowerzysty/jednośladu? (Uwaga: weryfikacja precyzyjnie wg `art. 24 ust. 7 pkt 3` i `ust. 8` PoRD: wolno na skrzyżowaniu o ruchu okrężnym lub kierowanym, a ponadto wolno wyprzedzać pojazd sygnalizujący zamiar skręcenia pod warunkiem niewjeżdżania na część jezdni przeznaczoną do ruchu w kierunku przeciwnym!).
8. `Slajd 08`: **Przejścia dla pieszych (`D-6`), przejazdy dla rowerzystów (`D-6a`), przejazdy kolejowe i tramwajowe (`art. 26 i 28`)** — bezwzględny zakaz wyprzedzania na nich i bezpośrednio przed nimi (wyjątek: przejście/przejazd o ruchu kierowanym!).
9. `Slajd 09`: **Zakaz wyprzedzania pojazdu uprzywilejowanego na obszarze zabudowanym!** — poza obszarem zabudowanym wolno wyprzedzić pojazd uprzywilejowany, ale w zabudowanym jest to ZABRONIONE!
10. `Slajd 10`: **Obowiązki kierowcy wyprzedzanego (`art. 24 ust. 6`) i zakaz wyprzedzania się ciężarówek na autostradach i ekspresowych (od 2023/2026!)** — zakaz przyspieszania przez wyprzedzanego, zjechanie możliwie blisko prawej krawędzi, zakaz wyprzedzania ciężarówek `>3,5 t` na A/S o 2 pasach w jednym kierunku (chyba że wyprzedzany jedzie znacznie wolniej niż dopuszczalna).
11. `Slajd 11`: **Podsumowanie pułapek wyprzedzania (Tabela Tak/Nie)**.
```

---

### - [ ] PROMPT 19: Moduł 13 (1h) — Omijanie, wymijanie, zmiana pasa, suwak, zawracanie i cofanie (10 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 13 (`1h` lekcyjna, `10` slajdów)** w `osk_modules_block2_priority_maneuvers.dart` precyzyjnie rozróżniającą manewry często mylone na egzaminie.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (10 SLAJDÓW):
1. `Slajd 01`: **Wyprzedzanie vs Omijanie vs Wymijanie — definicje 1:1 z `art. 2 PoRD`** — ruchomy pojazd = wyprzedzanie; nieruchomy pojazd/przeszkoda = omijanie; ruch z przeciwka = wymijanie (zawsze zachowując bezpieczny odstęp i zjeżdżając w prawo!).
2. `Slajd 02`: **Zakazy omijania (`art. 26 i 27`)** — bezwzględny zakaz omijania pojazdu, który zatrzymał się przed przejściem dla pieszych lub przejazdem dla rowerów; zakaz omijania aut czekających przed zaporami kolejowymi; kiedy wolno ominąć tramwaj na przystanku (tylko przy wysepce dla pasażerów!).
3. `Slajd 03`: **Zmiana pasa ruchu (`art. 22 ust. 4`) — kto ma pierwszeństwo?** — zmieniający pas musi ustąpić pojazdowi jadącemu tym pasem oraz wjeżdżającemu na niego z prawej strony (gdy dwa auta zmieniają pas na środkowy jednocześnie, wygrywa ten z PRAWEJ strony!).
4. `Slajd 04`: **Jazda na suwak (`art. 22 ust. 4a PoRD`) — Diagram `'zipper_merge_suwak'`** — DWA warunki obowiązkowe: 1. Znaczne zmniejszenie prędkości (korek), 2. Zanikanie pasa lub przeszkoda. Zasada 1:1 (przy kończącym się 1 pasie) vs zasada `1 z lewego + 1 z prawego` przed jednym z pasa środkowego (przy 3 -> 1)! Dlaczego dojeżdżamy do samego końca zanikającego pasa!
5. `Slajd 05`: **Zmiana kierunku jazdy (skręt w prawo i w lewo) — do której krawędzi podjeżdżamy (`art. 22 ust. 2`)?** — w prawo do prawej krawędzi, w lewo do osi jezdni (dwukierunkowa) lub do **lewej krawędzi (jednokierunkowa `D-3`!)**.
6. `Slajd 06`: **Zawracanie (`art. 22 ust. 6`) — gdzie NIE wolno zawracać?** — w tunelu, na moście, na wiadukcie, na drodze jednokierunkowej (`D-3`), na autostradzie i ekspresowej (poza wyznaczonymi przejazdami służb – nigdy!), przy `B-21`, `B-23`, `P-4`, `C-5`, `S-3` w lewo bez strzałki zawracania.
7. `Slajd 07`: **Cofanie (`art. 23 ust. 1 pkt 3`) — zasady i bezwzględne zakazy** — zakaz cofania w tunelu, na moście, na wiadukcie, na autostradzie i na drodze ekspresowej (nawet gdy minąłeś zjazd!).
8. `Slajd 08`: **Obowiązek zachowania szczególnej ostrożności podczas cofania i pomoc innej osoby przy ograniczonej widoczności**.
9. `Slajd 09`: **Kiedy włączamy kierunkowskaz, a kiedy NIE wolno wprowadzać w błąd?** — wjazd na łuk drogi (bez kierunkowskazu), omijanie z przekroczeniem osi lub zmianą pasa (z kierunkowskazem).
10. `Slajd 10`: **Podsumowanie zakazów manewrów w tunelu / na moście / na autostradzie**.
```

---

### - [ ] PROMPT 20: Moduł 14 (1h) — Zatrzymanie i postój (`art. 46–50 PoRD`) (10 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 14 (`1h` lekcyjna, `10` slajdów)** w `osk_modules_block2_priority_maneuvers.dart` obejmującą wszystkie ustawowe zakazy zatrzymywania i postoju wraz z dokładnymi wymiarami w metrach.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (10 SLAJDÓW):
1. `Slajd 01`: **Zatrzymanie (unieruchomienie <= 1 min lub wynikające z warunków ruchu) vs Postój (> 1 min)** — praktyczne skutki różnicy na znakach `B-35` i `B-36`.
2. `Slajd 02`: **Zatrzymanie na jezdni, poboczu oraz postój przy lewej krawędzi (`art. 46`)** — obowiązek zatrzymania na poboczu (jeśli dostępne!), a gdy przy krawędzi jezdni: możliwie blisko niej i równolegle. Wyjątki lewej krawędzi: droga jednokierunkowa `D-3` oraz droga dwukierunkowa o małym ruchu w obszarze zabudowanym!
3. `Slajd 03`: **Parkowanie na chodniku (`art. 47` i `T-30`)** — 3 warunki parkowania kołami jednego boku lub przedniej osi na chodniku (brak zakazu `B-35`/`B-36`, DMC <= `2,5 t`, pozostawienie min. **`1,5 m`** dla pieszych + brak utrudniania ruchu pieszych!).
4. `Slajd 04`: **Wszystkie zakazy ZATRZYMANIA z metrami (`art. 49 ust. 1`) — Diagram `'parking_distances_49'`**:
   - `10 m` przed i za przejazdem kolejowym, tramwajowym, skrzyżowaniem,
   - `10 m` przed (i za na dwukierunkowej >1 pas / jednokierunkowej: dokładnie `10 m` przed przejściem dla pieszych / przejazdem dla rowerzystów oraz na drodze dwukierunkowej o dwóch pasach ruchu również za nim!),
   - `15 m` od słupka lub tablicy przystanku (oraz na całej długości zatoki przystankowej!),
   - `15 m` od punktów krańcowych wysepki, jeżeli jezdnia z prawej jej strony ma tylko 1 pas ruchu.
5. `Slajd 05`: **Pozostałe zakazy ZATRZYMANIA (`art. 49 ust. 1`)** — w tunelu, na moście, na wiadukcie, na pasie między jezdniami, na drodze dla rowerów, na pasie rowerowym, w strefie z `P-21`, na autostradzie i ekspresowej (poza wyznaczonymi miejscami).
6. `Slajd 06`: **Zakazy POSTOJU (`art. 49 ust. 2`)** — w miejscu utrudniającym wjazd/wyjazd (brama, garaż, parking), przed i za wjazdem, przed urządzeniem podziemnym (hydrant!), w strefie zamieszkania poza wyznaczonymi miejscami, dłuższy niż `24h` postój pojazdu bez tablic/wraku.
7. `Slajd 07`: **Zatrzymanie w warunkach niedostatecznej widoczności i obowiązkowe oświetlenie postojowe (`art. 52`)**.
8. `Slajd 08`: **Bezpieczne otwieranie drzwi po zatrzymaniu („Holenderski chwyt” prawą ręką, żeby odruchowo spojrzeć za ramię na nadjeżdżającego rowerzystę!)**.
9. `Slajd 09`: **Kiedy Policja/Straż Miejska może odholować auto na koszt właściciela (`art. 130a PoRD` + `T-24` + koperta `P-20` z `T-29`)**.
10. `Slajd 10`: **Ściągawka liczbowa `1 min | 1,5 m | 2,5 t | 10 m | 15 m` z mikro-pytaniami**.
```

---

### - [ ] PROMPT 21: Moduł 15 (1h) — Piesi, rowerzyści, hulajnogi elektryczne, UTO i UWR (10 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 15 (`1h` lekcyjna, `10` slajdów)** w `lib/features/osk/data/modules/osk_modules_block3_participants_conditions.dart`, poświęconą niechronionym uczestnikom ruchu (piesi, rowerzyści, hulajnogi elektryczne, UTO, UWR) wg stanu prawnego 2026.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (10 SLAJDÓW):
1. `Slajd 01`: **Pieszy wchodzący vs znajdujący się na przejściu (`art. 13 i 26`)** — obowiązki kierowcy (zmniejszyć prędkość przed `D-6`!) oraz obowiązki pieszego (**bezwzględny zakaz korzystania z telefonu lub innego urządzenia elektronicznego rozpraszającego uwagę podczas wchodzenia i przechodzenia przez jezdnię/torowisko!** + zakaz wchodzenia bezpośrednio przed jadący pojazd).
2. `Slajd 02`: **Pieszy a TRAMWAJ — śmiertelna pułapka egzaminacyjna!** — pieszy **wchodzący** na przejście NIE ma pierwszeństwa przed tramwajem (ma je dopiero, gdy już **znajduje się** na przejściu!).
3. `Slajd 03`: **Gdzie pieszy idzie poza obszarem zabudowanym i po zmroku?** — lewą stroną drogi (poboczem, by widzieć nadjeżdżające auta!), obowiązkowe elementy odblaskowe poza obszarem zabudowanym po zmierzchu!
4. `Slajd 04`: **Rowerzysta na drodze (`art. 27 i 33 PoRD`)** — przejazd dla rowerzystów (`D-6a`/`P-11` — NIE wolno rozjechać rowerzysty znajdującego się już na przejeździe oraz przy skręcie w drogę poprzeczną!), wyprzedzanie rowerzysty w odstępie **minimum `1 metr`**!
5. `Slajd 05`: **Śluza dla rowerów, kontrapas i „przeprowadzanie vs przejeżdżanie po pasach `D-6`”** — rowerzysta NIE może przejechać rowerem wzdłuż przejścia dla pieszych `D-6` (musi zsiąść i przeprowadzić rower; inaczej traci pierwszeństwo!).
6. `Slajd 06`: **Kiedy rowerzysta może jechać chodnikiem?** — 3 ustawowe wyjątki: 1. Opieka nad dzieckiem do 10 lat na rowerze, 2. Szerokość chodnika `>= 2 m` przy drodze z limitem `>50 km/h` i braku drogi dla rowerów, 3. Trudne warunki pogodowe (śnieg, ulewa, gołoledź, mgła).
7. `Slajd 07`: **Hulajnoga elektryczna — przepisy 2026** — limit `20 km/h`, obowiązek jazdy drogą/pasem dla rowerów, jezdnią tylko gdy limit `<= 30 km/h` i brak drogi dla rowerów, chodnikiem wyjątkowo z **prędkością zbliżoną do pieszego (~6 km/h)** i ustępując pieszym! Zakaz przewożenia pasażera i zwierząt!
8. `Slajd 08`: **UTO (Urządzenia Transportu Osobistego – monocykl, segway) vs UWR (rolki, wrotki, deskorolka bez napędu)** — UWR traktowane jak pieszy (`art. 2 pkt 18a`), wolno jechać po drodze dla rowerów i chodniku!
9. `Slajd 09`: **Osoby z niepełnosprawnością i seniorzy (`art. 26 ust. 7`)** — szczególna ostrożność i bezwzględny obowiązek zatrzymania pojazdu przy białej lasce lub widocznej niepełnosprawności!
10. `Slajd 10`: **Podsumowanie praw i prędkości pieszych, rowerów, hulajnóg i UTO**.
```

---

### - [ ] PROMPT 22: Moduł 16 (1h) — Przejazdy kolejowe, tramwaje, autobusy i pojazdy uprzywilejowane (10 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 16 (`1h` lekcyjna, `10` slajdów)** w `osk_modules_block3_participants_conditions.dart`.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (10 SLAJDÓW):
1. `Slajd 01`: **Przejazdy kolejowe z zaporami (`A-9`), półzaporami i niestrzeżone (`A-10`, `G-3`, `G-4`)** — słupek wskaźnikowy `G-1a/b/c` (`300 / 200 / 100 m`).
2. `Slajd 02`: **4 Bezwarunkowe Zakazy na Przejeździe Kolejowym (`art. 28 ust. 3 PoRD`)** — 1. Objeżdżanie opuszczonych zapór, 2. Wjeżdżanie gdy opuszczanie się rozpoczęło lub podnoszenie nie zostało zakończone!, 3. Wjazd gdy po drugiej stronie brak miejsca na kontynuowanie jazdy, 4. Wyprzedzanie i omijanie przed przejazdem.
3. `Slajd 03`: **Co robić, gdy auto zgaśnie lub rogatki zamkną się za Tobą na przejeździe kolejowym?** — nie zatrzymuj się przed szlabanem! Wyłam rogatkę (konstrukcja jest łamana celowo, na słupku jest żółta naklejka z numerem `112` i ID przejazdu!).
4. `Slajd 04`: **Autobus komunikacji publicznej włączający się z przystanku (`art. 18 PoRD`)** — obowiązek ułatwienia wjazdu (zmniejszenie prędkości, nawet zatrzymanie!) wyłącznie **w obszarze zabudowanym** przy wyraźnym sygnalizowaniu kierunkowskazem (z wyjątkiem autobusu szkolnego!).
5. `Slajd 05`: **Autobus szkolny (pomarańczowa tablica) i przewóz dzieci (`art. 18a` i `57a`)** — kiedy kierujący ma obowiązek bezwzględnego zatrzymania się (gdy wyświetlany jest znak `STOP` lub wysiadają dzieci), zarówno w mieście, jak i poza nim!
6. `Slajd 06`: **Pojazd uprzywilejowany (`art. 53 PoRD`) — KIEDY dokładnie jest uprzywilejowany?** — MUSI mieć włączone jednocześnie **światła błyskowe niebieskie (lub niebieskie+czerwone) ORAZ sygnały dźwiękowe o zmiennym tonie** + światła mijania/drogowe! Sama niebieska lampa bez dźwięku (np. kolumna bez sygnału) = zwykłe obowiązki poza zezwoleniem na przejazd? Uwaga: na egzaminie oba sygnały razem czynią pojazd uprzywilejowanym!
7. `Slajd 07`: **Pojazd z żółtymi sygnałami błyskowymi (`art. 54 PoRD` – pomoc drogowa, śmieciarka, pług, pilot)** — NIE jest pojazdem uprzywilejowanym! Nie musisz mu ustępować pierwszeństwa, ale zachowaj szczególną ostrożność.
8. `Slajd 08`: **Korytarz życia (`art. 9 ust. 2 PoRD`) — Diagram `'emergency_corridor'`** — dokładny kierunek zjazdu na 2 pasach vs 3 i więcej pasach (tylko lewy pas zjeżdża w lewo, wszystkie pozostałe w prawo!), ZAKAZ jazdy za karetką w korytarzu życia!
9. `Slajd 09`: **Kolumna pieszych, wojskowa i rowerzystów** — zasady wymijania i zakaz wjeżdżania pomiędzy pojazdy kolumny!
10. `Slajd 10`: **Podsumowanie i mikro-pytania o kolej, autobusy i korytarz życia**.
```

---

### - [ ] PROMPT 23: Moduł 17 (1h) — Autostrady, drogi ekspresowe, tunele i awaria/holowanie (10 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 17 (`1h` lekcyjna, `10` slajdów)** w `osk_modules_block3_participants_conditions.dart`.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (10 SLAJDÓW):
1. `Slajd 01`: **Autostrada (`D-9`) vs Droga ekspresowa (`D-7`) — kto NIE ma prawa wjechać?** — piesi, rowery, motorowery, hulajnogi, zaprzęgi, ciągniki rolnicze i pojazdy wolnobieżne (`< 40 km/h` na autostradzie brak możliwości rozwinięcia tej prędkości!).
2. `Slajd 02`: **Zasady włączania się na pasie rozbiegowym i zjeżdżania pasem zjazdowym** — nigdy nie stawaj na początku pasa rozbiegowego czekając na lukę; rozpędź się na całej długości pasa rozbiegowego i włącz płynnie!
3. `Slajd 03`: **5 absolutnych zakazów na A i S (`art. 45 i 23`)** — zakaz zawracania, zakaz cofania, zakaz zatrzymywania poza wyznaczonymi miejscami (MOP!), zakaz wjazdu na pas awaryjny, zakaz holowania na autostradzie (tylko specjalne pojazdy pomocy drogowej do najbliższego zjazdu!).
4. `Slajd 04`: **Jazda w tunelu (`D-37` / `D-38`, `art. 47a`)** — zakaz zawracania, cofania, zatrzymywania; przy zatrzymaniu z powodu zatoru obowiązkowy **odstęp min. `5 m`** od poprzedzającego pojazdu; zapalanie świateł mijania w tunelu (nie dziennych!); wyłączenie silnika przy dłuższym postoju.
5. `Slajd 05`: **Awaria pojazdu na autostradzie / drodze ekspresowej — procedury ratujące życie (`art. 50`)** — zjazd na pas awaryjny, światła awaryjne, **trójkąt ostrzegawczy `100 m` za pojazdem** (Diagram `'breakdown_triangle_distances'`), kamizelki odblaskowe, wszyscy pasażerowie za barierę ochronną!
6. `Slajd 06`: **Sygnalizowanie awarii poza obszarem zabudowanym (`30–50 m`) i w obszarze zabudowanym (na pojeździe/tuż za nim `<= 1 m`)**.
7. `Slajd 07`: **Kiedy wolno, a kiedy NIE wolno holować pojazdu? (`art. 31 PoRD`)** — NIE wolno holować na autostradzie, pojazdu z niesprawnym układem kierowniczym lub hamulcowym (chyba że wyklucza konieczność ich użycia – sztywny hol/laweta), dwóch pojazdów naraz, pojazdu z przyczepą!
8. `Slajd 08`: **Warunki techniczne holowania** — długość połączenia giętkiego (`4–6 m`, oznaczone na biało-czerwono lub chorągiewką), sztywnego (`do 3 m`), prędkości (`30 km/h` w mieście, `60 km/h` poza miastem), światła (pojazd holujący włącza mijania, holowany pozycyjne w niedostatecznej widoczności + trójkąt z tyłu po lewej, NIE światła awaryjne!).
9. `Slajd 09`: **Co zrobić w razie pożaru w tunelu (kluczki w aucie, wyjście awaryjne w stronę przeciwną do dymu)**.
10. `Slajd 10`: **Zestawienie liczb z Modułu 17 (`5 m | 30-50 m | 100 m | 4-6 m | 3 m | 30/60 km/h`)**.
```

---

### - [ ] PROMPT 24: Moduł 18 (1h) — Światła zewnętrzne i jazda w trudnych warunkach (10 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 18 (`1h` lekcyjna, `10` slajdów)** w `osk_modules_block3_participants_conditions.dart` szczegółowo omawiającą oświetlenie pojazdów i bezpieczną jazdę w ekstremalnej pogodzie.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (10 SLAJDÓW):
1. `Slajd 01`: **Światła do jazdy dziennej (DRL) vs Światła mijania (`art. 51 PoRD`)** — kiedy wolno jechać wyłącznie na dziennych (od świtu do zmierzchu w warunkach normalnej przejrzystości powietrza), a kiedy MUSISZ przełączyć na mijania (zmierzch, deszcz, mgła, śnieg, tunel!). Uwaga: z dziennymi z tyłu nie świecą światła pozycyjne!
2. `Slajd 02`: **Światła drogowe („długie”) — kiedy używać i kiedy ZAWSZE przełączyć na mijania** — od zmierzchu do świtu na nieoświetlonych drogach, ale natychmiast na mijania przed pojazdem z przeciwka, jadącym przed Tobą (oślepianie przez lusterka!), kolumną pieszych, pojazdem szynowym lub wodnym!
3. `Slajd 03`: **Światła przeciwmgłowe przednie vs tylne (`art. 30 i 51`)** — przednie wolno przy zmniejszonej przejrzystości powietrza + w nocy na drodze krętej oznaczonej odpowiednimi znakami (`T-5`). **Tylne przeciwmgłowe TYLKO wtedy, gdy widoczność spadnie poniżej `50 metrów`!** (Gdy widoczność się poprawi — natychmiast wyłącz, bo oślepiają!).
4. `Slajd 04`: **Światła pozycyjne, postojowe (z jednej strony w obszarze zabudowanym!), awaryjne (tylko postój uszkodzony lub gwałtowne hamowanie na A/S, nigdy podziękowanie ani parkowanie „na chwilę”!) i cofania**.
5. `Slajd 05`: **Sygnalizowanie manewrów i użycie świateł przy omijaniu vs przejeździe przez skrzyżowanie**.
6. `Slajd 06`: **Jazda we mgle, ulewnym deszczu i zjawisko aquaplaningu** — jak powstaje poduszka wodna, jakie opony jej zapobiegają i co zrobić (NIE hamuj gwałtownie, trzymaj kierownicę prosto, ujmij gazu!).
7. `Slajd 07`: **Jazda zimą na śniegu i gołoledzi („czarny lód” na mostach, wiaduktach i przy lasach)** — łagodne operowanie gazem, kierownicą i hamulcem, ruszanie z 2. biegu na śliskim.
8. `Slajd 08`: **Jazda w nocy (olśnienie przez auto z przeciwka — patrz na prawą krawędź jezdni!), zmęczenie i mikrosen (1–2s snu przy `120 km/h` = `66 m` bez kontroli!)**.
9. `Slajd 09`: **Silny wiatr boczny (wyjazd z lasu, mosty, mijanie TIR-a)** — trzymaj kierownicę obiema rękami.
10. `Slajd 10`: **Ściągawka kontrolek świateł (Zielone vs Niebieska vs Żółta)**.
```

---

### - [ ] PROMPT 25: Moduł 19 (1h) — Przewóz osób, dzieci, ładunków i przyczep `Kat. B / Kod 96 / B+E` (10 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 19 (`1h` lekcyjna, `10` slajdów)** w `osk_modules_block3_participants_conditions.dart`, wyczerpującą wszystkie zasady przewozu osób, fotelików dziecięcych, ładunków i przyczep.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (10 SLAJDÓW):
1. `Slajd 01`: **Pasy bezpieczeństwa (`art. 39 PoRD`) i 5 ustawowych zwolnień z zapinania pasów** — zaświadczenie lekarskie o przeciwwskazaniach, kobieta o widocznej ciąży, taksówkarz podczas przewozu pasażera, instruktor/egzaminator podczas szkolenia/egzaminu, policjant/służby przy przewozie zatrzymanego, choroba/akcja ratownicza, cofanie!
2. `Slajd 02`: **Przewóz dzieci w fotelikach (`art. 39 ust. 3`)** — obowiązek do **`150 cm`** wzrostu (bez limitu wieku!). Wyjątek: dziecko powyżej `135 cm` jeśli waga przekracza możliwości fotelika (wtedy z tyłu w pasach), oraz 3. dziecko z tyłu w pasach gdy nie mieszczą się 3 foteliki (powyżej 3 lat!).
3. `Slajd 03`: **Dziecko na przednim fotelu pasażera — ZABÓJCZA PUŁAPKA AIRBAG!** — zakaz przewożenia dziecka tyłem do kierunku jazdy na przednim siedzeniu, jeśli poduszka powietrzna pasażera jest AKTYWNA!
4. `Slajd 04`: **Przewóz pasażerów i zakaz przewozu nietrzeźwego na motocyklu / w przestrzeni ładunkowej** — nie wolno przekraczać liczby miejsc z dowodu rejestracyjnego (`S.1`), a za przewożenie powyżej 2 osób ponad limit grozi zatrzymanie prawa jazdy na 3 miesiące!
5. `Slajd 05`: **Przewóz ładunków (`art. 61 PoRD`) — Diagram `'loading_overhang_limits'`** — masa nie może przekraczać ładowności z dowodu, ładunek nie może zasłaniać świateł ani tablic rejestracyjnych!
6. `Slajd 06`: **Wymiary wystającego ładunku z przodu, z tyłu i z boku:**
   - Z przodu: max `0,5 m` od przedniej płaszczyzny obrysu i max `1,5 m` od siedzenia kierowcy!
   - Z tyłu: max `2,0 m` od tylnej płaszczyzny obrysu!
   - Z boku: szerokość całkowita z ładunkiem max `2,55 m` (a wystający ponad `23 cm` z boku musi być oznaczony!).
7. `Slajd 07`: **Oznaczenie wystającego ładunku** — powyżej `0,5 m` z tyłu: chorągiewka barwy czerwonej (`50x50 cm`) lub dwie białe i dwie czerwone pasy, a w warunkach niedostatecznej widoczności światło czerwone + odblask!
8. `Slajd 08`: **Przyczepy z Kategorią B — kluczowa matematyka DMC (`art. 6 ustawy o kierujących`)**:
   - Samochód do `3,5 t` + przyczepa lekka (do `750 kg`) = zespół do **`4250 kg` na zwykłej Kat. B**!
   - Samochód + przyczepa inna niż lekka (`> 750 kg`) = suma DMC maksymalnie `3,5 t` na zwykłej Kat. B (lub `4250 kg` po zdaniu praktyki na **`Kod 96`** w WORD; powyżej = **`B+E`**!).
9. `Slajd 09`: **Technika jazdy z przyczepą (wężykowanie, hamulec najazdowy, nacisk na hak, limit 70/80 km/h)**.
10. `Slajd 10`: **Podsumowanie wymiarów i mas przewozowych (`150 cm | 0,5 m | 2,0 m | 2,55 m | 750 kg | 4,25 t`)**.
```

---

### - [ ] PROMPT 26: Moduł 20 (2h) — Budowa pojazdu, Zadanie 1 WORD, ADAS, Auta Elektryczne (EV) i Eco-Driving (12 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 20 (`2h` lekcyjne, `12` slajdów)** w `lib/features/osk/data/modules/osk_modules_block4_tech_firstaid_law.dart`, łączącą klasyczną budowę auta (Zadanie 1 na placu WORD) z nowoczesną motoryzacją 2026 (ADAS, EV, hybrydy).

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (12 SLAJDÓW):
1. `Slajd 01`: **Pozycja za kierownicą, zagłówek, lusterka i MARTWE POLE (Diagram `'blind_spot_mirrors'`)**.
2. `Slajd 02`: **Zadanie 1 na placu WORD — Czynności pod maską (olej, chłodzący, hamulcowy, spryskiwacze, sygnał dźwiękowy)** — dokładnie co, gdzie i na jakim silniku (olej na płaskim i zimnym między MIN a MAX; chłodniczy na zimnym!).
3. `Slajd 03`: **Zadanie 1 na placu WORD — Wszystkie 9 świateł zewnętrznych** — jak włączyć i jak sprawdzić każde z nich (światła STOP + cofania przy pomocy egzaminatora!).
4. `Slajd 04`: **Ogumienie i koła** — minimalna ustawowa głębokość bieżnika **`1,6 mm`** (zalecana zimą `4 mm`, latem `3 mm`), różne opony na jednej osi zabronione, ciśnienie wg tabliczki producenta, dokręcanie koła po zmianie.
5. `Slajd 05`: **Obowiązkowe wyposażenie samochodu osobowego w Polsce** — TYLKO **gaśnica ABC** (sprawna i łatwo dostępna w kabinie!) oraz **trójkąt ostrzegawczy** z homologacją! (Kamizelka i apteczka są zalecane, ale w polskim prawie dla zwykłego auta osobowego nie są obowiązkowe, natomiast w wielu krajach UE już tak!).
6. `Slajd 06`: **Układy wspomagania hamowania i trakcji: ABS, EBD, BAS, ASR, ESP (ESC)** — jak działa każdy z nich i co NIE działa wbrew fizyce.
7. `Slajd 07`: **Podsterowność vs Nadsterowność — dokładna reakcja kierowcy w poślizgu**.
8. `Slajd 08`: **Nowoczesne systemy ADAS w autach 2024–2026 (obowiązkowe wg GSR2!)** — `AEB` (autonomiczne hamowanie awaryjne), `LKA/LDW` (asystent pasa ruchu), `ISA` (inteligentny asystent prędkości), `ACC` (aktywny tempomat), `eCall` (automatyczne powiadamianie `112` przy wypadku!).
9. `Slajd 10`: **Samochody elektryczne (EV) i hybrydowe (HEV/PHEV)** — zielone tablice rejestracyjne, przywileje (jazda po buspasach i darmowe parkowanie wg ustawy o elektromobilności!), bezgłośne ruszanie (system `AVAS` ostrzegający pieszych!), rekuperacja energii i specyfika pożaru baterii trakcyjnej.
10. `Slajd 11`: **Eco-Driving (Ekonomiczna i Ekologiczna Jazda)** — hamowanie silnikiem (`0,0 l/100 km`), szybkie przejście do wysokiego biegu, przewidywanie sygnalizacji, ciśnienie w oponach i zbędny bagaż na dachu.
11. `Slajd 12`: **Kontrolki ostrzegawcze deski rozdzielczej — kolory Czerwony vs Żółty vs Zielony/Niebieski** + link do Wirtualnego Kokpitu!
```

---

### - [ ] PROMPT 27: Moduł 21 (2h) — Pierwsza Pomoc Przedmedyczna (ERC 2026) i Wypadek Drogowy (12 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 21 (`2h` lekcyjne, `12` slajdów)** w `osk_modules_block4_tech_firstaid_law.dart`, w 100% zgodną z aktualnymi wytycznymi Europejskiej Rady Resuscytacji (ERC) oraz polskim prawem karnym/drogowym.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (12 SLAJDÓW):
1. `Slajd 01`: **Obowiązek udzielenia pomocy (`art. 162 KK` i `art. 44 PoRD`)** — kara za nieudzielenie pomocy (do 3 lat więzienia!), różnica między kolizją (nikt nie ranny – usuń pojazdy!) a wypadkiem (są ranni/zabici – NIE przestawiaj pojazdów i wezwij Policję + Pogotowie!).
2. `Slajd 02`: **Bezpieczeństwo własne ratownika i zabezpieczenie miejsca wypadku** — kamizelka, światła awaryjne, trójkąt, zaciągnięcie ręcznego i wyłączenie zapłonu w rozbitym aucie.
3. `Slajd 03`: **Skuteczne wezwanie pomocy pod `112` / `999` — 5 kluczowych informacji** (Gdzie? Co się stało? Ilu poszkodowanych? W jakim stanie? Twoje dane — nigdy nie rozłączaj się pierwszy!).
4. `Slajd 04`: **Ocena przytomności i oddechu (`max 10 sekund`) — Wzrok, Słuch, Czucie** — odchylenie głowy (ręka na czole, dwa palce pod żuchwą) i szukanie min. 2 prawidłowych oddechów w 10 s (uwaga na oddech agonalny – pojedyncze westchnienia to BRAK oddechu = rozpocznij RKO!).
5. `Slajd 05`: **Algorytm RKO u osoby dorosłej (`30 : 2`, `100–120/min`, głębokość `5–6 cm`)** — środek klatki piersiowej, wyprostowane łokcie, pełna relaksacja klatki po uciśnięciu; jeśli nie chcesz/nie umiesz robić wdechów (np. krwotok z ust) — prowadź ciągłe uciśnięcia klatki bez przerw!
6. `Slajd 06`: **Defibrylator AED — jak używać w 4 prostych krokach** — 1. Włącz AED (mówi po polsku!), 2. Przyklej elektrody na gołą suchą klatkę (prawy obojczyk + lewy bok pod pachą), 3. Odsuń wszystkich podczas analizy i wyładowania, 4. Natychmiast wróć do RKO 30:2!
7. `Slajd 07`: **RKO u dziecka i niemowlęcia — kluczowa różnica na egzaminie!** — zaczynasz od **5 oddechów ratowniczych** (przyczyną u dzieci jest zwykle niedotlenienie!), potem `30:2` (lub `15:2` dla przeszkolonych), u niemowlęcia uciśnięcia 2 palcami na głębokość 1/3 klatki.
8. `Slajd 08`: **Pozycja bezpieczna ustalona (boczna)** — TYLKO gdy poszkodowany jest nieprzytomny, ale **PRAWIDŁOWO ODDYCHA** (chroni drogi oddechowe przed zapadaniem języka i zachłyśnięciem, sprawdzaj oddech co 1 minutę!).
9. `Slajd 09`: **Ewakuacja z pojazdu — Chwyt Rauteka** — kiedy wolno wyciągać poszkodowanego z auta (TYLKO bezpośrednie zagrożenie życia: pożar, woda, konieczność RKO!).
10. `Slajd 10`: **Motocyklista po wypadku — zdejmowanie kasku** — NIE zdejmuj kasku jeśli jest przytomny lub oddycha; ZDEJMIJ we dwie osoby (stabilizując szyję) jeśli nie oddycha lub wymiotuje!
11. `Slajd 11`: **Tamowanie masywnych krwotoków, oparzenia, wstrząs i zadławienia (`5 uderzeń między łopatki -> 5 uciśnięć nadbrzusza`)**.
12. `Slajd 12`: **Co powinno znaleźć się w dobrej apteczce samochodowej (rękawiczki, maseczka RKO, folia NRC srebrno-złota, opatrunki – brak leków!)**.
```

---

### - [ ] PROMPT 28: Moduł 22 (2h) — Dokumenty, badania, alkohol, punkty karne i Egzamin WORD od kuchni (11 slajdów)

```text
ZADANIE:
Napisz kompletną, ekspercką treść **Modułu 22 (`2h` lekcyjne, `11` slajdów)** w `osk_modules_block4_tech_firstaid_law.dart`, kończącą cały 30-godzinny kurs OSK i przygotowującą kursanta na realia posiadania prawa jazdy oraz samego dnia egzaminu w WORD.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (11 SLAJDÓW):
1. `Slajd 01`: **Dokumenty kierowcy w Polsce vs za granicą** — w Polsce nie musisz wozić plastiku prawa jazdy ani dowodu rejestracyjnego (sprawdzenie w CEPiK, mObywatel), ALE **za granicą zawsze musisz mieć fizyczny plastik, dowód rejestracyjny i Zieloną Kartę w krajach spoza porozumienia**!
2. `Slajd 02`: **Obowiązkowe ubezpieczenie OC posiadacza pojazdu mechanicznego** — czym różni się OC (szkody wyrządzone innym) od AC i NNW, drakońskie kary UFG za brak ciągłości OC (nawet przez 1 dzień!).
3. `Slajd 03`: **Okresowe badania techniczne pojazdu (`3 – 2 – 1` rok!)** — nowe auto: pierwsze badanie przed upływem 3 lat, drugie przed upływem 2 lat od pierwszego, następnie co 1 rok! (Wyjątki: instalacja LPG, TAXI, nauka jazdy `L` — badanie co 1 rok od samego początku!).
4. `Slajd 04`: **Alkohol i środki odurzające (`0,2‰` vs `0,5‰`)** — poniżej `0,2‰` dopuszczalne w PL; `0,2‰ – 0,5‰` = stan po użyciu alkoholu (wykroczenie: zakaz prowadzenia 6 mies.–3 lata!); **`> 0,5‰` = stan nietrzeźwości (PRZESTĘPSTWO z art. 178a KK, do 3 lat więzienia + konfiskata pojazdu przy `>= 1,5‰`!)**.
5. `Slajd 05`: **Punkty karne i okres próbny młodego kierowcy (`20 pkt` vs `24 pkt`)** — w pierwszym roku od otrzymania prawa jazdy limit wynosi **20 punktów karnych** (przekroczenie = całkowite cofnięcie uprawnień, brak kursu redukującego!); po roku limit to **24 punkty**; punkty kasują się po **1 roku od uiszczenia grzywny**!
6. `Slajd 06`: **Recydywa drogowa i mandaty za prędkość 2026** — za wybrane ciężkie wykroczenia (prędkość `>30 km/h`, przejazd na czerwonym, omijanie przed `D-6`, wyprzedzanie na przejściu) powtórzone w ciągu **2 lat** mandat rośnie **DWUKROTNIE** (do `5000 zł`)!
7. `Slajd 07`: **Kiedy Policja zatrzymuje prawo jazdy na 3 miesiące (`art. 135`)?** — przekroczenie prędkości o **`> 50 km/h`** w obszarze zabudowanym ORAZ przewożenie liczby osób przekraczającej liczbę miejsc w dowodzie o więcej niż 2 osoby!
8. `Slajd 08`: **Przebieg Egzaminu Państwowego Teoretycznego w WORD** — 20 pytań podstawowych (`20s+15s`) + 12 specjalistycznych (`50s`), bez możliwości cofania się do poprzednich pytań, 68/74 pkt zalicza!
9. `Slajd 09`: **Przebieg Egzaminu Praktycznego w WORD (Plac + 17 zadań w mieście)** — minimum 40 min jazdy w mieście (możliwe skrócenie po 25 min po zaliczeniu wszystkich zadań!), kiedy powtarzasz zadanie na placu (raz przy drobnym błędzie jak zgaśnięcie silnika), a kiedy egzaminator natychmiast przerywa egzamin (**Tabela nr 1 błędów – np. wymuszenie pierwszeństwa, przejazd na czerwonym, najechanie na ciągłą P-4, potracenie pachołka**).
10. `Slajd 10`: **Jak opanować stres na egzaminie w WORD i złożyć ewentualne zastrzeżenia / odwołanie** — wniosek o unieważnienie egzaminu do Marszałka Województwa (nagranie wideo z auta!).
11. `Slajd 11`: **Gratulacje! Jesteś gotowy do Testu Zaliczeniowego Modułu 22 i Egzaminu Wewnętrznego OSK**.
```

---

### - [ ] PROMPT 29: Głęboka rozbudowa merytoryczna modułu motocyklowego `Kat. A/A1/A2/AM`

```text
ZADANIE:
Przeprowadź gruntowny audyt i rozbudowę merytoryczną `lib/features/osk/presentation/specialist/osk_motorcycle_specialist_module_screen.dart` (oraz wydziel dane do `osk_motorcycle_curriculum_data.dart`), aby poziom wiedzy dla motocyklistów dorównywał specjalistycznym podręcznikom instruktorów Kat. A.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE:
1. Rozbuduj treść o brakujące kluczowe zagadnienia egzaminacyjne WORD dla `Kat. A`:
   - **Dokładne parametry placu manewrowego Kat. A/A1/A2:**
     - *Slalom wolny („Bramki” i „Ósemka”)*: 5 przejazdów po ósemce + dwukrotny przejazd przez bramki bez podparcia nogą i bez potrącenia pachołków,
     - *Slalom szybki*: prędkość średnia min. **`30 km/h`** (na min. 2. biegu!),
     - *Ominięcie przeszkody*: prędkość min. **`50 km/h`** przed linią początku manewru (bezwzględny warunek pomiaru radarem WORD!),
     - *Ruszanie na wzniesieniu* oraz *Hamowanie do zatrzymania w wyznaczonym miejscu* i *Hamowanie awaryjne* (min. `50 km/h` na mokrym/suchym).
   - **Fizyka jazdy i technika bezpieczeństwa motocyklisty:**
     - Przeciwskręt (dlaczego powyżej ~25 km/h pchnięcie prawej manetki pochyla motocykl w prawo),
     - Zjawisko *shimmy*, *highside* vs *lowside*, hamowanie w złożeniu na zakręcie (wyprostowanie motocykla przed maksymalnym hamowaniem!),
     - Jazda w grupie (szyk zakładkowy!), przewożenie pasażera (podnóżki, uchwyty, synchronizacja w pochyleniu),
     - Obowiązkowy strój egzaminacyjny kursanta na egzaminie w WORD (kask z homologacją, kurtka z długim rękawem, długie spodnie, pełne buty zakrywające kostkę, rękawice zakrywające dłoń!) + wymagania dla kasku i przewozu dziecka do 7 lat na motocyklu (`max 40 km/h`!).
2. Dodaj interaktywny mini-quiz `8 pytań` wyłącznie dla `Kat. A` na dole modułu.
3. Napisz/zaktualizuj test `test/features/osk/osk_motorcycle_specialist_module_test.dart`.
```

---

### - [ ] PROMPT 30: Głęboka rozbudowa merytoryczna modułu zawodowego `Kat. C/C+E/D`

```text
ZADANIE:
Przeprowadź audyt i rozbudowę merytoryczną `lib/features/osk/presentation/specialist/osk_professional_truck_bus_module_screen.dart` o zaawansowane zagadnienia **Pakietu Mobilności, Tachografów G2V2, mocowania ładunków i specyfiki autobusów (`Kat. D`)**.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE:
1. Rozbuduj zawartość o kluczowe wymogi egzaminacyjne `Kat. C / C+E / D`:
   - **Tachograf cyfrowy 2. generacji (G2V2) i Pakiet Mobilności:** automatyczne zapisywanie przekroczeń granic, załadunków/rozładunków, tryb *OUT* (poza zakresem WE 561/2006), zasady **promu/pociągu** (regularny odpoczynek 11h może być przerwany max 2 razy czynnościami łącznie do `1h`!), **załoga dwuosobowa** (odpoczynek dzienny min. `9h` w okresie `30h` od rozpoczęcia pracy, przez pierwszą godzinę obecność drugiego kierowcy fakultatywna!), **jazda w porze nocnej** (limit łącznej pracy do 10h w dobie jeśli praca wykonywana w porze nocnej!).
   - **Mocowanie ładunków (`Norma EN 12195-1`):** siły działające na ładunek podczas hamowania (`0,8 G` do przodu!), na boki (`0,5 G`), do tyłu (`0,5 G`); rodzaje pasów (`LC` zdolność mocowania vs `STF` napięcie wstępne), kąt mocowania, maty antypoślizgowe.
   - **Układy hamulcowe pneumatyczne i zwalniacze (retarder / intarder / hamulec górski)** — dlaczego na długich zjazdach z gór nie wolno palić hamulców zasadniczych i jak używać retardera!
   - **Dopuszczalne naciski na osie (`11,5 t` oś napędowa!) oraz specyfika `Kat. D`** (wyjścia awaryjne, młoteczki, gaśnice w autobusie, przejazd przez przejazdy kolejowe i strefy ślepe autobusu).
2. Napisz/zaktualizuj test `test/features/osk/osk_professional_truck_bus_module_test.dart`.
```

---

### - [ ] PROMPT 31: Głęboka rozbudowa merytoryczna modułu `Kat. T / B+E`

```text
ZADANIE:
Przeprowadź audyt i rozbudowę merytoryczną `lib/features/osk/presentation/specialist/osk_tractor_trailer_module_screen.dart`, wzbogacając go o pełną wiedzę inżynieryjno-prawną dla `Kat. T` oraz przyczep `B+E`.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE:
1. Rozbuduj materiał o brakujące pytania z bazy WORD:
   - **Klasyfikacja przyczep (`O1 <= 0,75 t`, `O2 0,75–3,5 t`, `O3`, `O4`)** oraz obowiązkowe wyposażenie w hamulec najazdowy / pneumatyczny (jedno- i dwuprzewodowy).
   - **Stosunek DMC przyczepy do DMC pojazdu ciągnącego (`art. 62 PoRD`):** rzeczywista masa całkowita przyczepy ciągniętej przez samochód osobowy/ciężarowy do `3,5 t` nie może przekraczać rzeczywistej masy pojazdu ciągnącego (a dla przyczepy z hamulcem najazdowym max stosunek wynikający z homologacji `1,33:1` przy `B+E` / terenowych!).
   - **Zasady sprzęgania przyczepy z ciągnikiem/samochodem krok po kroku** (kliny pod koła, sprzęg, linka zabezpieczająca hamulca najazdowego, złącze elektryczne świateł, przewody pneumatyczne żółty – sterujący i czerwony – zasilający, sprawdzenie świateł!).
   - **Przewóz drużyny roboczej na przyczepie ciągnika (`art. 63`)** — maksymalna prędkość `20 km/h`, max `5` osób w skrzyni ładunkowej lub warunki siedzeń.
   - **Pojazdy ponadgabarytowe i maszyny rolnicze z hederem** (obowiązek demontażu zespołu żniwnego na drodze publicznej, zezwolenia powyżej szerokości `2,55 m` / `3,00 m`).
2. Napisz/zaktualizuj test `test/features/osk/osk_tractor_trailer_module_test.dart`.
```

---

### - [ ] PROMPT 32: Rozbudowa Trenera Pierwszej Pomocy (AED, zadławienia, oparzenia) i Symulatora Placu WORD (wszystkie parkowania)

```text
ZADANIE:
Rozbuduj `lib/features/osk/presentation/osk_first_aid_interactive_trainer_screen.dart` oraz `lib/features/practical/presentation/osk_maneuvering_yard_simulator_screen.dart`, aby nie ograniczały się tylko do podstaw, lecz uczyły wszystkich manewrów i scenariuszy wymaganych na egzaminie.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. W `OskFirstAidInteractiveTrainerScreen`:
   - Dodaj **Interaktywny Symulator Obsługi Defibrylatora AED** (wizualne rozmieszczenie 2 elektrod na sylwetce tułowia + instrukcja głosowa/komunikaty: „Trwa analiza rytmu – nie dotykaj pacjenta”, „Zalecane wyładowanie – wciśnij migający przycisk”, powrót do metronomu `30:2`).
   - Rozbuduj scenariusze urazowe o **Zadławienia (5 uderzeń w okolicę międzyłopatkową + 5 uciśnięć nadbrzusza – chwyt Heimlicha)** oraz **Oparzenia (chłodzenie letnią wodą `~15–20°C` przez `15–20 minut`, zakaz zrywania wtopionego ubrania i smarowania maściami!)**.
2. W `OskManeuveringYardSimulatorScreen`:
   - Dodaj **Wizualny Trener Wszystkich 3 Rodzajów Parkowania Egzaminacyjnych w WORD** (`Prostopadłe przodem/tyłem`, `Skośne przodem`, `Równoległe tyłem między 2 autami – „koperta”`) z dokładnymi punktami odniesienia w lusterkach i ilością dopuszczalnych korekt na egzaminie w WORD (`1 korekta` przy wyjeździe/wjeździe!).
3. Napisz/zaktualizuj testy `test/features/osk/osk_first_aid_interactive_trainer_test.dart` oraz `test/features/practical/osk_maneuvering_yard_simulator_test.dart`.
```

---

### - [ ] PROMPT 33: Aktualizacja trybu dwujęzycznego (`OskForeignStudentBilingualHelper`) dla 22 modułów (`PL + UA/EN/DE`)

```text
ZADANIE:
Rozszerz `lib/features/osk/services/osk_foreign_student_bilingual_helper.dart`, aby kursanci obcojęzyczni w OSK (`UA`, `EN`, `DE`) otrzymywali pełne wsparcie terminologiczne i podsumowania dwujęzyczne dla wszystkich nowych **22 Modułów Wykładowych**, w tym słownika nowych pojęć (`suwak`, `korytarz życia`, `ADAS`, `EV`, `AED`, `tachograf`, `recydywa`).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dodaj w `OskForeignStudentBilingualHelper` mapowania kluczowych tytułów, zasad i 40 nowych pojęć z Modułów `01..22` (tak aby łączny słownik pojęć egzaminacyjnych dla obcokrajowców przekroczył `140` haseł w `PL / UA / EN / DE`).
2. Upewnij się, że `OskLecturePlayerScreen` w trybie dwujęzycznym płynnie wyświetla przetłumaczone podpowiedzi również dla nowych pól `legalBasisPl` i `mnemonicTipPl`.
3. Napisz test jednostkowy `test/features/osk/osk_bilingual_22_modules_test.dart`.
```

---

### - [ ] PROMPT 34: Automatyczny Audytor Głębokości i Zgodności Prawnej Kursu OSK (`test/features/osk/osk_curriculum_depth_and_accuracy_test.dart`)

```text
ZADANIE:
Stwórz w `test/features/osk/osk_curriculum_depth_and_accuracy_test.dart` bezwzględny test jakościowy (CI/CD Guard), który weryfikuje merytorykę i głębokość wszystkich 22 modułów e-learningu OSK, aby żaden moduł nie pozostał powierzchowny ani sprzeczny z prawem 2026.

SZCZEGÓŁOWE WYMAGANIA WERYFIKACYJNE:
Test musi sprawdzić automatycznie w `OskCourseCurriculumCatalog.allModules`:
1. Dokładnie **`22` moduły**, o numerach `1..22` i sumie `legalHoursCount == 30` godzin lekcyjnych.
2. Łączna liczba slajdów across all modules **`>= 220` slajdów** (każdy moduł min. `10` slajdów!).
3. Każdy slajd ma:
   - niepuste `legalBasisPl`, `mnemonicTipPl`, `practicalExamplePl`, `keyRuleHighlightPl`, `wordTrapWarningPl`,
   - minimum `3` merytoryczne akapity (`bodyParagraphsPl.length >= 3`),
   - każdy wskazany kod w `relatedSignCodes` istnieje w `assets/road_signs_pl.json`.
4. Minimum `60%` slajdów w każdym module posiada interaktywne mikro-pytanie kontrolne `inlineCheck` z poprawnym zakresem `correctOptionIndex`.
5. **Zakaz przestarzałych lub błędnych informacji prawnych** (asercje wykrywające błędy merytoryczne): żaden slajd nie może twierdzić, że w nocy obowiązuje `60 km/h` jako aktualny limit, że dziecko w foteliku ma limit wieku `12 lat` zamiast `150 cm`, że `B-25` zakazuje wyprzedzania motocykla jednośladowego, albo że zwykły autobus ma na autostradzie `140 km/h`.
```

---

### - [ ] PROMPT 35: Aktualizacja i przejście 100% testów OSK, Panelu Admina i E2E B2B pod 22 moduły

```text
ZADANIE:
Zaktualizuj wszystkie istniejące testy jednostkowe, widżetowe, obciążeniowe i E2E w katalogach `test/features/osk/`, `test/features/osk_admin/` oraz `test/e2e/`, tak aby 100% testów było spójnych z nową, 22-modułową architekturą Kursu OSK 2.0.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Sprawdź i dostosuj testy sprawdzające liczbę modułów (`15` -> `22`), liczbę pytań w teście modułowym (`10` -> `12`), nowe bloki tematyczne na mapie kursu (`OskCourseRoadmapScreen`), harmonogram grup kursowych (`OskAdminCourseGroupsView`) oraz `OskStudentTrainingCardScreen`.
2. Uruchom pełen pakiet testów projektu: `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub` i napraw ewentualne niezgodności aż do **100% zielonych testów (`0` failed, `0` skipped)**.
```

---

### - [ ] PROMPT 36: 🏆 Finałowa Certyfikacja Merytoryczna OSK 2.0

```text
ZADANIE:
Przeprowadź finałową certyfikację całego systemu po rozbudowie merytorycznej Kursu OSK 2.0 (Prompty 01–35):
1. Zweryfikuj, że wszystkie prompty `01..35` w `queue.md` mają status `- [x]`.
2. Uruchom `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze` (wymagany wynik: `No issues found!`).
3. Uruchom `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub` (wymagany wynik: 100% testów na zielono).
4. Zweryfikuj czystą budowę przeglądarkową na laptopy: `export PATH="$HOME/flutter/bin:$PATH" && flutter build web --release`.
5. Oznacz `PROMPT 36` jako `- [x]` w `queue.md` i zatwierdź w Git.
```
