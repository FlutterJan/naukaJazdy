# 🚀 QUEUE.MD — Master Plan Transformacji B2B dla Szkół Jazdy (OSK) & Flutter Web
## Kompletny Plan 100 Promptów (Paczki 1–4: Prompty 01–100): Oficjalne Znaki 1:1, Wersja Laptop/Web 16:9, Silnik „Przepustka do Auta”, System Kodów OSK, Panel Administracyjny, Symulatory 2D, Grafik Jazd, Automatyzacja Sprzedaży B2B oraz Głęboki Audyt i Naprawa Merytoryczna Bazy 3549 Pytań WORD 2026

> **INSTRUKCJA STERUJĄCA DLA AGENTA (HYDROGEN / ARGON / CLAUDE):**
> 1. Gdy użytkownik napisze: *„Wykonaj kolejny prompt z queue.md”* (lub *„Zrób prompt X”*), znajdź **pierwszy niezaznaczony prompt** z checkboxem `- [ ]`.
> 2. Przeczytaj pełną specyfikację tego promptu poniżej i zrealizuj **100% jego wymagań** — bez żadnych uproszczeń, bez komentarzy `// TODO`, bez zaślepek.
> 3. Po wdrożeniu kodu uruchom `flutter analyze` (musi zwrócić `No issues found!`) oraz uruchom/dopisz wskazane w prompcie testy jednostkowe i widżetowe (`flutter test --no-pub <ścieżka_testu>`).
> 4. Dopiero gdy `flutter analyze` i testy przejdą w 100% na zielono, **zaktualizuj ten plik `queue.md`**, zmieniając przy wykonanym prompcie `- [ ]` na `- [x]`, i krótko zaraportuj użytkownikowi wykonanie zadania.

---

## 📊 Tablica Postępu — Paczka 1 (Prompty 01–25)

### BLOK A: Oficjalne Polskie Znaki Drogowe 1:1 (Zero Zmyślonych Znaków) & Tablica Wykładowcy OSK
- [x] **PROMPT 01:** Audyt merytoryczny i rozbudowa `assets/road_signs_pl.json` (359+ znaków) wg Rozporządzenia („Czerwona Księga” Dz.U. 2019 poz. 2310) + powiązania z taryfikatorem i pułapkami WORD
- [x] **PROMPT 02:** Narzędzie `tool/fetch_official_polish_signs_svg.dart` + lokalna baza oficjalnych wektorów SVG (Public Domain, krój *Drogowskaz*) w `assets/signs_svg/`
- [x] **PROMPT 03:** Precyzyjny silnik geometryczny `PolishOfficialSignCanvas` (`CustomPainter` 1:1 wg *Czerwonej Księgi* dla tabliczek `T-*`, znaków z parametrami `B-33/B-18/B-15/B-16`, znaków poziomych `P-*` i sygnalizatorów `S-1..S-7`)
- [x] **PROMPT 04:** Przebudowa `RoadSignBadge` (`lib/features/signs/widgets/road_sign_badge.dart`) — architektura Official SVG + Red-Book Canvas 1:1, całkowite usunięcie zmyślonych fallbacków `Icons.*`
- [x] **PROMPT 05:** `QuestionSignLinkerService` — automatyczne rozpoznawanie i wyświetlanie klikalnych oficjalnych tarcz znaków pod każdym pytaniem egzaminacyjnym WORD i wyjaśnieniem AI Instruktora
- [x] **PROMPT 06:** Interaktywny Symulator Skrzyżowań z Łamanym Pierwszeństwem (`D-1` / `A-7` / `B-20` + tabliczki `T-6a` / `T-6c`) na ekranie szczegółów znaku (`road_sign_detail_screen.dart`)
- [x] **PROMPT 07:** Tryb „Tablica Wykładowcy OSK (Classroom & Projector Mode 16:9)” (`lib/features/signs/classroom_board_screen.dart`) do prowadzenia wykładów na rzutniku/telewizorze w szkołach jazdy
- [x] **PROMPT 08:** Moduł „Bliźniacze Znaki WORD – Najczęstsze Pomyłki Kursantów” w `road_sign_quiz_screen.dart` (porównania 1:1 par znaków mylonych na egzaminie)

### BLOK B: Wersja na Przeglądarkę na Laptopy (`Flutter Web`) i Interfejs Desktopowy 16:9 (WORD & OSK)
- [x] **PROMPT 09:** Abstrakcja platformowa `lib/core/platform/platform_env.dart` — eliminacja bezpośrednich wywołań `dart:io` z 11 plików i pełna kompilacja `flutter build web --release`
- [x] **PROMPT 10:** Webowy silnik multimediów egzaminacyjnych (`ExamMediaWebController`) — płynne buforowanie wideo MP4 i obrazów 16:9 w przeglądarce bez opóźnień startu licznika 20s/15s
- [x] **PROMPT 11:** Architektura `DesktopAppScaffold` (`lib/shared/layout/desktop_app_scaffold.dart`) — profesjonalny lewy Sidebar na laptopy (`>= 1024px`) z widżetem postępu kursu OSK i co-brandingiem szkoły
- [x] **PROMPT 12:** Stanowisko Egzaminacyjne WORD 1:1 na Laptopy (`DesktopWordExamStationLayout` w `exam_question_screen.dart`) — dwukolumnowy ekran 16:9 identyczny z komputerem w WORD
- [x] **PROMPT 13:** Kontroler Klawiatury Fizycznej (`ExamKeyboardShortcutsController`) — obsługa klawiszy `T`/`N`, `A`/`B`/`C`, `1`/`2`/`3`, `Spacja`, `Enter`, `I` (AI Instruktor) na laptopach wraz z oznaczeniami `[T]` / `[N]`
- [x] **PROMPT 14:** Desktopowy Dashboard Bento 16:9 (`dashboard_screen.dart`) — 3-kolumnowa siatka na laptopy z kartą „Przepustka do Auta (Status Kursu OSK)” i analityką gotowości
- [x] **PROMPT 15:** Konfiguracja PWA & Desktop Web (`web/index.html`, `web/manifest.json`) — instalacja na pulpicie Windows/macOS w biurach OSK, polski ekran ładowania i obsługa skrótów
- [x] **PROMPT 16:** Tryb „Stanowisko Egzaminacyjne w Biurze OSK (Kiosk Mode)” (`lib/features/osk/presentation/kiosk_exam_station_screen.dart`) z blokadą PIN instruktora

### BLOK C: Silnik „Przepustka do Auta” — 30-Godzinny E-Kurs OSK, Anti-Skip Timer i Egzamin Wewnętrzny
- [ ] **PROMPT 17:** Architektura danych Kursu OSK (`OskCourseCurriculumModel`, `OskModuleModel`, `OskLessonSlideModel`, `OskStudentProgressModel`, `OskCourseRepository`) zgodna z Rozporządzeniem Ministra Infrastruktury (30h lekcyjnych)
- [ ] **PROMPT 18:** Kompletna baza merytoryczna 15 Modułów Wykładowych OSK — Część 1 (Moduły 01–08: Przepisy ogólne, Znaki, Skrzyżowania, Sygnalizacja, Prędkość, Manewry, Piesi i Rowerzyści)
- [ ] **PROMPT 19:** Kompletna baza merytoryczna 15 Modułów Wykładowych OSK — Część 2 (Moduły 09–15: Kolej/Tramwaje, Autostrady, Trudne warunki, Budowa auta/Pod maską, Pierwsza pomoc RKO, Eco-Driving, Odpowiedzialność prawna)
- [ ] **PROMPT 20:** Silnik `OskStudyTimerService` (Anti-Skip Smart Timer & Activity Tracker) — wymóg art. 23 ustawy: minimalny czas na slajdzie, pauza przy bezczynności/zmianie karty i ewidencja godzin nauki
- [ ] **PROMPT 21:** Odtwarzacz E-Wykładów `OskLecturePlayerScreen` — interaktywne slajdy ze znakami SVG 1:1, czytaniem lektora (TTS), notatkami kursanta i przyciskiem „✨ Dopytaj AI Instruktora”
- [ ] **PROMPT 22:** Bramki Modułowe `OskModuleCheckpointQuizScreen` — obowiązkowy test zaliczeniowy (min. 80%) na końcu każdego z 15 modułów odblokowujący kolejny moduł
- [ ] **PROMPT 23:** Główny ekran ścieżki `OskCourseRoadmapScreen` („Przepustka do Auta”) — 5-etapowy lejek szkoleniowy wymagający zaliczenia wykładów, *Top 100 Pułapek* i *Centrum Powtórek* przed egzaminem wewnętrznym
- [ ] **PROMPT 24:** Silnik Oficjalnego Egzaminu Wewnętrznego OSK (`OskInternalExamService` & `OskInternalExamScreen`) — rygor państwowy 68/74 pkt, pełny zapis przebiegu i nadanie statusu „🟢 DOPUSZCZONY DO JAZD W AUCIE”
- [ ] **PROMPT 25:** Generator Oficjalnego Protokołu Egzaminu Wewnętrznego i Karty E-Learningu do Druku A4 dla Starostwa (`OskExamProtocolGenerator` + podgląd i eksport dokumentu z kodem QR)

---

## 🛠️ SZCZEGÓŁOWE SPECYFIKACJE PROMPTÓW (01–25)

---

### - [x] PROMPT 01: Audyt merytoryczny i rozbudowa `assets/road_signs_pl.json` wg Rozporządzenia („Czerwona Księga”)

```text
ZADANIE:
Przeprowadź pełny audyt merytoryczny i rozbudowę bazy polskich znaków drogowych w `assets/road_signs_pl.json` oraz modelu danych znaków w `lib/features/signs/`, tak aby 100% znaków zgadzało się 1:1 z Rozporządzeniem Ministra Infrastruktury oraz Spraw Wewnętrznych i Administracji w sprawie znaków i sygnałów drogowych oraz Załącznikiem („Szczegółowe warunki techniczne dla znaków i sygnałów drogowych” – Dz.U. 2019 poz. 2310).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE I MERYTORYCZNE:
1. Zweryfikuj strukturę wszystkich 359 znaków w `assets/road_signs_pl.json`:
   - Sprawdź, czy każdy kod znaku (`A-1`..`A-34`, `B-1`..`B-44`, `C-1`..`C-19`, `D-1`..`D-53`, `E-1`..`E-22c`, `F-1`..`F-22`, `G-1a`..`G-4`, `T-1`..`T-34`, `P-1a`..`P-25`, `S-1`..`S-7`) ma oficjalną polską nazwę 1:1 z Rozporządzeniem (zero potocznych lub zmyślonych nazw) oraz poprawne tłumaczenia `nameEn`, `nameDe`, `nameUk`.
2. Rozszerz schemat każdego znaku (z zachowaniem pełnej kompatybilności wstecznej parsera JSON) o pola:
   - `"officialAssetPath"`: ścieżka do lokalnego wektora SVG `assets/signs_svg/<normalized_code>.svg` (np. `assets/signs_svg/A-1.svg`, dla `C-13/16` -> `assets/signs_svg/C-13_16.svg`),
   - `"signShape"`: dokładny kształt geometryczny wg Czerwonej Księgi (`triangle_warning`, `triangle_inverted_yield`, `circle_prohibition`, `circle_mandatory`, `octagon_stop`, `square_info`, `diamond_priority`, `rectangle_plate`, `direction_arrow`, `cross_st_andrew`, `road_marking_horizontal`, `traffic_signal`),
   - `"wordTrapNotePl"`: krótka, konkretna wskazówka egzaminacyjna wyjaśniająca najczęstszy haczyk w WORD związany z tym znakiem (np. przy `B-36`: kogo dotyczy zakaz, czy dotyczy chodnika, jak działa z tabliczką `T-25a/b/c`; przy `D-40`: max 20 km/h, bezwzględne pierwszeństwo pieszych na całej szerokości drogi, zakaz postoju poza wyznaczonymi miejscami),
   - `"penaltyInfoPl"`: informacja o mandacie i punktach karnych za złamanie danego znaku wg aktualnego taryfikatora 2026 (np. dla `B-20 STOP`, `B-2 Zakaz wjazdu`, `B-25 Zakaz wyprzedzania`, `P-4 Linia podwójna ciągła`),
   - `"confusedWithCodes"`: lista kodów znaków najczęściej mylonych przez kursantów z tym znakiem (np. dla `B-35` -> `["B-36"]`, dla `A-6a` -> `["A-6b", "A-6c", "D-1"]`).
3. Napisz skrypt walidujący `tool/validate_road_signs_db.dart` oraz test jednostkowy `test/features/signs/road_signs_database_audit_test.dart`, który sprawdza:
   - unikalność i poprawność formatu wszystkich kodów znaków,
   - brak pustych nazw w 4 językach (`PL`, `EN`, `DE`, `UA`),
   - obecność `wordTrapNotePl`, `signShape` oraz poprawność referencji `confusedWithCodes` (każdy wskazany kod musi istnieć w bazie).
4. Uruchom `flutter analyze` i `flutter test --no-pub test/features/signs/road_signs_database_audit_test.dart`.
```

---

### - [x] PROMPT 02: Narzędzie `tool/fetch_official_polish_signs_svg.dart` + lokalna baza oficjalnych wektorów SVG w `assets/signs_svg/`

```text
ZADANIE:
Dodaj obsługę oficjalnych wektorowych plików SVG polskich znaków drogowych (Public Domain, art. 4 pkt 2 ustawy o prawie autorskim) i utwórz lokalną bazę `assets/signs_svg/` wraz z narzędziem pobierająco-generującym `tool/fetch_official_polish_signs_svg.dart`.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dodaj pakiet `flutter_svg` do `pubspec.yaml` (lub sprawdź dostępne pakiety i skonfiguruj `assets/signs_svg/` w sekcji `flutter: assets:` w `pubspec.yaml`).
2. Napisz narzędzie CLI `tool/fetch_official_polish_signs_svg.dart`, które:
   - Dla każdego z 359 znaków z `assets/road_signs_pl.json` potrafi pobrać oficjalny plik SVG z katalogu polskich znaków drogowych Wikimedia Commons (`Znak_<CODE>.svg` z zachowaniem User-Agent i retry/rate-limit) ORAZ posiada wbudowany, 100% zgodny z geometrią Załącznika do Rozporządzenia generator czystych plików `.svg` (`assets/signs_svg/<normalized_code>.svg`) dla wszystkich znaków offline, tak aby w repozytorium fizycznie znalazł się komplet ważnych plików `.svg` dla każdego znaku z `road_signs_pl.json`.
   - Każdy plik SVG w `assets/signs_svg/` musi używać wyłącznie oficjalnych kolorów z Załącznika do Rozporządzenia:
     - Żółty ostrzegawczy: `#F5B800` / obwódka czerwona `#D40000`,
     - Czerwony zakazu / STOP: `#D40000`, tło białe `#FFFFFF`,
     - Niebieski nakazu i informacji: `#0055A5`,
     - Zielony kierunkowy / ekspresowy: `#007A33`,
     - Pomarańczowy objazdowy: `#FF7F00`,
     - Asfalt dla znaków poziomych `P-*`: `#374151` z białym/żółtym malowaniem pasów.
3. Wygeneruj plik manifestu `assets/signs_svg/manifest.json` zawierający mapowanie `code -> filename` oraz weryfikację kompletności 100% znaków z `assets/road_signs_pl.json`.
4. Napisz test `test/features/signs/official_svg_assets_test.dart` weryfikujący, że dla każdego znaku z `assets/road_signs_pl.json` istnieje niepusty, poprawny składniowo plik `.svg` w `assets/signs_svg/`.
5. Uruchom `flutter analyze` i `flutter test --no-pub test/features/signs/official_svg_assets_test.dart`.
```

---

### - [x] PROMPT 03: Precyzyjny silnik geometryczny `PolishOfficialSignCanvas` (`CustomPainter` 1:1 wg *Czerwonej Księgi*)

```text
ZADANIE:
Stwórz w `lib/features/signs/widgets/polish_official_sign_canvas.dart` dedykowany, ultra-precyzyjny silnik rysowania polskich znaków drogowych 1:1 wg geometrii Załącznika do Rozporządzenia („Czerwona Księga”), który zastąpi wszelkie przybliżone ikonki i będzie rysował oficjalne polskie piktogramy, tabliczki `T-*`, znaki poziome `P-*` oraz sygnalizatory `S-1..S-7`.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. `PolishOfficialSignCanvas` musi rysować z dokładnością co do proporcji z Rozporządzenia:
   - **Znaki ostrzegawcze (`A-1`..`A-34`):** trójkąt równoboczny skierowany wierzchołkiem w górę z promieniem zaokrąglenia naroży `r`, proporcjonalną czerwoną obwódką, żółtym licem `#F5B800` i dokładnymi czarnymi piktogramami (zakręty `A-1`..`A-4`, skrzyżowania `A-5`, `A-6a`..`A-6e` z właściwymi grubościami wlotów drogi z pierwszeństwem i podporządkowanej, `A-7` odwrócony trójkąt z podwójną ramką, `A-8` rondo z 3 strzałkami w kółko, `A-9`/`A-10` przejazd kolejowy z zaporami i lokomotywą, `A-11`/`A-11a` nierówności/próg zwalniający, `A-12a/b/c` zwężenia, `A-14` roboty drogowe, `A-15` śliska jezdnia, `A-16`/`A-17` przejście dla pieszych/dzieci, `A-18a/b` zwierzęta, `A-21` tramwaj, `A-22`/`A-23` stromy zjazd/podjazd z dokładnym `%`, `A-24` rowerzyści, `A-29` sygnalizacja świetlna trójkolorowa, `A-30` wykrzyknik).
   - **Znaki zakazu (`B-1`..`B-44`):** dokładne tarcze okrągłe z czerwoną obwódką, ukośnym pasem pod kątem 45° (gdy przepis tego wymaga), dokładne sylwetki pojazdów (osobowy, ciężarowy, autobus, motocykl, rower, ciągnik, wózek, pojazd z materiałami niebezpiecznymi/wybuchowymi/zatruwającymi wodę), dokładne wartości liczbowe z oficjalnymi jednostkami (`t`, `m`, `km/h`) dla `B-15`, `B-16`, `B-17`, `B-18`, `B-19`, `B-20 STOP` (ośmiokąt foremny z białą obwódką), `B-21`/`B-22` zakaz skrętu, `B-23` zakaz zawracania, `B-25`/`B-26` zakaz wyprzedzania (czarny i czerwony samochód obok siebie!), `B-33` ograniczenie prędkości, `B-35` (jedna ukośna kreska na niebieskim tle), `B-36` (dwie skrzyżowane kreski `X` na niebieskim tle), `B-37`/`B-38` (`I` i `II` na tle zakazu postoju), `B-39`/`B-43` strefy zakazu postoju i strefa Tempo 30.
   - **Znaki nakazu (`C-1`..`C-19`):** niebieskie koła `#0055A5` z białymi strzałkami o proporcjach grotu wg rozporządzenia, `C-12` ruch okrężny, `C-13` rower, `C-16` pieszy, `C-13/16` łączone z podziałem poziomym i pionowym, `C-14` prędkość minimalna, `C-18` łańcuchy przeciwśniegowe.
   - **Znaki informacyjne (`D-1`..`D-53`), kierunku (`E-*`), uzupełniające (`F-*`) i dodatkowe (`G-*`):** `D-1` (żółty romb w białej ramce), `D-2` (przekreślony czarnym pasem z 5 liniami!), `D-3` jednokierunkowa, `D-6`/`D-6a`/`D-6b` przejście dla pieszych/przejazd dla rowerzystów na białym trójkącie, `D-15`..`D-18` przystanki i parkingi, `D-19`/`D-20` TAXI, `D-23` stacja paliw, `D-40`/`D-41` strefa zamieszkania (biały piktogram dziecka z piłką, dorosłego, domu i auta na niebieskiej tablicy!), `D-42`/`D-43` czarna sylwetka zabudowy miejskiej na białym tle, `D-44`/`D-45` strefa płatnego parkowania, `D-52`/`D-53` strefa ruchu, `G-1a/b/c/d/e/f` słupki wskaźnikowe z 3/2/1 czerwonymi pasami skośnymi w odpowiednią stronę, `G-3`/`G-4` krzyż św. Andrzeja (pojedynczy i podwójny z czerwoną obwódką!).
   - **Tabliczki do znaków (`T-1`..`T-34`):** szczególnie tabliczki łamanego pierwszeństwa `T-6a` i `T-6c` (gruba czarna linia pokazująca rzeczywisty przebieg drogi z pierwszeństwem i cienkie linie wlotów podporządkowanych!), `T-1a`, `T-2`, `T-3a`, `T-24` (holowanie pojazdu), `T-25a/b/c` (strzałki początek/kontynuacja/odwołanie zakazu), `T-27` („Agatka”), `T-29` (koperta dla niepełnosprawnych), `T-30` (sposób ustawienia pojazdu na chodniku i jezdni).
   - **Znaki poziome (`P-1a`..`P-25`) i Sygnalizatory (`S-1`..`S-7`):** widok jezdni z góry z realistycznym malowaniem linii (`P-1` przerywana, `P-2` pojedyncza ciągła, `P-3` jednostronnie przekraczalna, `P-4` podwójna ciągła, `P-7` krawędziowa, `P-8` strzałki kierunkowe, `P-10` zebra, `P-12`/`P-13`/`P-14` linie zatrzymania bezwzględnego i warunkowego z trójkątami, `P-17` przystanek, `P-21` powierzchnia wyłączona z ruchu) oraz sygnalizatory `S-1`, `S-2` (z zieloną strzałką warunkowego skrętu!), `S-3` kierunkowy, `S-4`/`S-7` pasy ruchu.
2. Zero użycia przypadkowych ikonek `Icons.*` z Material Design wewnątrz tarczy znaku!
3. Napisz test widżetowy `test/features/signs/polish_official_sign_canvas_test.dart`, który renderuje wszystkie 359 znaków i potwierdza brak błędów rysowania.
```

---

### - [x] PROMPT 04: Przebudowa `RoadSignBadge` — architektura Official SVG + Red-Book Canvas 1:1

```text
ZADANIE:
Przebuduj `lib/features/signs/widgets/road_sign_badge.dart`, aby korzystał z nowej architektury 1:1 (`assets/signs_svg/` + `PolishOfficialSignCanvas`), całkowicie usuwając zmyślone fallbacki oparte na ogólnych ikonach Material.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Kolejność renderowania w `RoadSignBadge`:
   - Warstwa 1: Lokalny oficjalny plik SVG (`assets/signs_svg/<normalized_code>.svg`) lub `PolishOfficialSignCanvas` (który gwarantuje natychmiastowe, bezbłędne wyrysowanie wektorowe w 60 FPS zarówno na mobile, jak i we `Flutter Web`).
   - Warstwa 2 (opcjonalnie, jeśli podano zewnętrzny `imageUrl` http/https): `CachedNetworkImage` z fallbackiem do warstwy 1.
2. Dodaj w `RoadSignBadge` tryb wysokiego kontrastu / powiększenia (`interactiveZoomOnTap: bool = false`), który po kliknięciu w tarczę znaku otwiera modal z dużym podglądem 1:1, kodem znaku, pełną nazwą i zasadą prawną.
3. Sprawdź i zaktualizuj wszystkie miejsca w aplikacji używające `RoadSignBadge` (`road_signs_home_screen.dart`, `road_signs_list_screen.dart`, `road_sign_detail_screen.dart`, `road_sign_quiz_screen.dart`).
4. Uruchom `flutter analyze` oraz pełny zestaw testów modułu znaków (`flutter test --no-pub test/features/signs/`).
```

---

### - [x] PROMPT 05: `QuestionSignLinkerService` — klikalne oficjalne znaki pod każdym pytaniem egzaminacyjnym WORD

```text
ZADANIE:
Stwórz serwis `lib/features/signs/services/question_sign_linker_service.dart`, który automatycznie wykrywa znaki drogowe powiązane z dowolnym pytaniem egzaminacyjnym WORD i wyświetla pod wyjaśnieniem pytania (oraz w panelu „✨ Zapytaj AI Instruktora”) interaktywny pasek oficjalnych tarcz znaków 1:1.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. `QuestionSignLinkerService`:
   - Analizuje treść pytania, oficjalne wyjaśnienie oraz kategorię tematyczną (`1..22.csv`, szczególnie działy: *Znaki ostrzegawcze*, *Znaki zakazu*, *Znaki nakazu*, *Znaki informacyjne*, *Znaki poziome*, *Pierwszeństwo na skrzyżowaniach*, *Sygnalizacja świetlna*).
   - Wykrywa jawne kody znaków w tekście (np. `A-7`, `B-20`, `D-1`, `T-6a`, `S-2`, `P-4`, `C-12`, `D-40`, `B-36`) ORAZ rozpoznaje nazwy znaków po słowach kluczowych (np. „strefa zamieszkania” -> `D-40`, „ustąp pierwszeństwa” -> `A-7`, „znak STOP” -> `B-20`, „linia podwójna ciągła” -> `P-4`, „zielona strzałka / sygnalizator S-2” -> `S-2`, „ruch okrężny / rondo” -> `C-12` + `A-8`, „przejazd kolejowy” -> `G-3` + `A-9`/`A-10`).
   - Zwraca uporządkowaną listę do 4 najbardziej adekwatnych obiektów znaków z `road_signs_pl.json`.
2. Stwórz widżet `RelatedRoadSignsStrip` (`lib/features/signs/widgets/related_road_signs_strip.dart`), który:
   - Wyświetla poziomy pasek z tarczami wykrytych znaków (`RoadSignBadge`), ich kodem, krótką nazwą i tagiem „Pułapka WORD”.
   - Po kliknięciu w znak otwiera dolny arkusz (BottomSheet / Dialog na laptopie) z pełną kartą znaku, zasadą pierwszeństwa i mandatem, bez przerywania trwającej sesji nauki!
3. Wbuduj `RelatedRoadSignsStrip`:
   - Na ekranie nauki pytań (`lib/ekranPytania.dart`) po udzieleniu odpowiedzi (w sekcji wyjaśnienia),
   - Na ekranie szczegółów wyników egzaminu (`lib/features/exam/exam_results_screen.dart`),
   - W arkuszu `AiInstructorSheet` (`lib/features/ai_instructor/`).
4. Napisz testy jednostkowe i widżetowe `test/features/signs/question_sign_linker_test.dart` sprawdzające poprawne wykrywanie kodów i nazw znaków oraz otwieranie podglądu znaku.
```

---

### - [x] PROMPT 06: Interaktywny Symulator Skrzyżowań z Łamanym Pierwszeństwem (`D-1` / `A-7` / `B-20` + `T-6a` / `T-6c`)

```text
ZADANIE:
Stwórz interaktywny widżet edukacyjny `BrokenPriorityIntersectionSimulator` (`lib/features/signs/widgets/broken_priority_simulator.dart`) i wbuduj go w ekran szczegółów znaku (`lib/features/signs/road_sign_detail_screen.dart`) dla znaków pierwszeństwa (`D-1`, `A-7`, `B-20`, `A-5`, `T-6a`, `T-6b`, `T-6c`, `T-6d`, `C-12`).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dlaczego to daje 1 000 000% przewagi: 70% błędów kursantów na teorii i podczas pierwszych jazd w OSK dotyczy skrzyżowań z **łamanym pierwszeństwem przejazdu (`D-1` + `T-6a` vs `A-7` + `T-6c`)**, gdzie na drodze z pierwszeństwem spotykają się dwa pojazdy i o pierwszeństwie między nimi rozstrzyga reguła prawej ręki!
2. Widżet `BrokenPriorityIntersectionSimulator` pozwala kursantowi (lub wykładowcy w OSK):
   - Przełączać między 4 najczęstszymi scenariuszami z egzaminu WORD:
     1. *Łamane pierwszeństwo w lewo (`D-1` + `T-6a`) — dwa pojazdy na drodze głównej*,
     2. *Wjazd z drogi podporządkowanej (`A-7` + `T-6c`) — dwa pojazdy na drodze podporządkowanej*,
     3. *Skrzyżowanie równorzędne (`A-5`) — reguła prawej ręki + skręt w lewo*,
     4. *Rondo (`C-12` + `A-7`) vs rondo bez `A-7` (tramwaj zjeżdżający z ronda ma pierwszeństwo!)*.
   - Kliknąć przycisk **„▶ Pokaż kolejność przejazdu (1 → 2 → 3)”**, który uruchamia płynną animację ruchu pojazdów na skrzyżowaniu z ponumerowanymi wektorami toru jazdy i komentarzem krok po kroku („1. Jedzie pojazd B (jest na drodze z pierwszeństwem i po prawej stronie pojazdu A) → 2. Jedzie nasz pojazd A → 3. Jedzie pojazd C z drogi podporządkowanej”).
3. Dodaj również przycisk szybkiego przejścia do symulatora z głównego ekranu znaków (`road_signs_home_screen.dart`).
4. Napisz test widżetowy `test/features/signs/broken_priority_simulator_test.dart` weryfikujący zmianę scenariuszy i działanie animacji kolejności przejazdu.
```

---

### - [x] PROMPT 07: Tryb „Tablica Wykładowcy OSK (Classroom & Projector Mode 16:9)” (`classroom_board_screen.dart`)

```text
ZADANIE:
Stwórz dedykowany ekran dla wykładowców i instruktorów szkół jazdy: `lib/features/signs/classroom_board_screen.dart` („Tablica Wykładowcy OSK – Tryb Sali Wykładowej 16:9”), który pozwala wykładowcy wyświetlać znaki i sytuacje drogowe na laptopie podłączonym do rzutnika lub telewizora w sali wykładowej OSK.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Funkcje `ClassroomBoardScreen`:
   - **Porównywarka Znaków Na Żywo (Split-Screen 1–4 znaki):** wykładowca może jednym kliknięciem wybrać od 1 do 4 znaków (np. `B-35`, `B-36`, `B-37`, `B-38`) i wyświetlić je obok siebie w ogromnym rozmiarze z wyraźnym porównaniem: *Co oznacza?*, *Kogo dotyczy?*, *Co grozi za złamanie?*, *Jaki jest haczyk w WORD?*.
   - **Tablica Sytuacyjna Skrzyżowania (Laser Pointer & Rysik Wykładowcy):** wykładowca może włączyć wirtualny wskaźnik laserowy lub rysik (czerwony/żółty/zielony flamaster na ekranie) i narysować na żywo strzałkę lub zaznaczyć element tarczy znaku podczas tłumaczenia kursantom na sali!
   - **Szybka Wyszukiwarka Kodów z Klawiatury:** wpisanie z klawiatury np. `B20` lub `D40` natychmiast przełącza tablicę na ten znak bez szukania myszką.
   - **Przełącznik Kontrastu Rzutnika (Projector High-Contrast Light / Dark):** specjalny tryb wysokiego kontrastu dostosowany do tanich projektorów w salach wykładowych OSK.
2. Dodaj przycisk otwierający `ClassroomBoardScreen` w `road_signs_home_screen.dart` (z ikoną rzutnika/ekranu i etykietą „Tryb Wykładowcy / Rzutnik 16:9”).
3. Napisz test widżetowy `test/features/signs/classroom_board_screen_test.dart` weryfikujący porównywanie wielu znaków, szybkie wyszukiwanie po kodzie i narzędzie rysika.
```

---

### - [x] PROMPT 08: Moduł „Bliźniacze Znaki WORD – Najczęstsze Pomyłki Kursantów” w `road_sign_quiz_screen.dart`

```text
ZADANIE:
Rozbuduj `lib/features/signs/road_sign_quiz_screen.dart` oraz `road_signs_home_screen.dart` o specjalny tryb treningowy **„Bliźniacze Znaki WORD (25 Par, na których oblewają kursanci)”**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Zdefiniuj kuratorowany katalog 25 par/trójek bliźniaczych znaków najczęściej mylonych na egzaminie państwowym WORD, m.in.:
   - `B-35` (Zakaz postoju >1 min) vs `B-36` (Zakaz zatrzymywania się nawet na 1 sekundę),
   - `A-6a` vs `A-6b` vs `A-6c` vs `A-5` (Skrzyżowanie z drogą podporządkowaną po obu stronach / z prawej / z lewej vs równorzędne!),
   - `D-40` (Strefa zamieszkania – 20 km/h, pieszy ma pierwszeństwo wszędzie, progi bez znaków) vs `D-42` (Obszar zabudowany – 50 km/h) vs `D-52` (Strefa ruchu),
   - `C-13/16` z kreską poziomą (wspólna droga dla pieszych i rowerów – pieszy i rower razem) vs `C-13/16` z kreską pionową (oddzielne pasy dla pieszych i rowerów po lewej/prawej stronie!),
   - `B-21` (Zakaz skręcania w lewo – zakazuje też zawracania!) vs `B-23` (Zakaz zawracania – pozwala skręcić w lewo!),
   - `D-6` (Przejście dla pieszych) vs `D-6b` (Przejście dla pieszych i przejazd dla rowerzystów) vs `A-16` (Ostrzeżenie przed przejściem dla pieszych),
   - `P-12` (Linia bezwzględnego zatrzymania – STOP) vs `P-13` (Linia warunkowego zatrzymania złożona z trójkątów) vs `P-14` (Linia warunkowego zatrzymania złożona z prostokątów przed sygnalizatorem),
   - `G-1a` (3 pasy – 300 m do przejazdu) vs `G-1b` (2 pasy – 200 m) vs `G-1c` (1 pas – 100 m),
   - `G-3` (Krzyż św. Andrzeja jednotorowy) vs `G-4` (wielotorowy).
2. W trybie „Bliźniacze Znaki WORD” użytkownik widzi obie tarcze obok siebie wraz z tabelą kluczowych różnic („Co wolno przy lewym znaku, a czego kategorycznie nie wolno przy prawym”) oraz szybki quiz pojedynkowy (Duel Quiz), w którym musi w 8 sekund wskazać właściwy znak do opisanej sytuacji drogowej.
3. Napisz test widżetowy `test/features/signs/twin_signs_duel_test.dart`.
```

---

### - [x] PROMPT 09: Abstrakcja platformowa `lib/core/platform/platform_env.dart` i pełna kompilacja `Flutter Web`

```text
ZADANIE:
Przystosuj cały kod aplikacji do bezbłędnej kompilacji i działania w przeglądarce internetowej na laptopach (`Flutter Web`), eliminując wszystkie bezpośrednie, niezabezpieczone użycia `dart:io` w `lib/`.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Stwórz w `lib/core/platform/platform_env.dart` wieloplatformową fasadę (z warunkowym importem `platform_env_io.dart` / `platform_env_web.dart`), która bezpiecznie udostępnia:
   - `bool get isWeb`, `bool get isIOS`, `bool get isAndroid`, `bool get isDesktopBrowser`, `bool get isFlutterTest`.
2. Przejrzyj wszystkie 11 plików w `lib/`, które importują `dart:io` (m.in. `lib/features/paywall/services/subscription_service.dart`, `lib/core/services/offline_media_manager.dart`, `lib/core/services/notification_service.dart`, `lib/core/services/quick_actions_service.dart`, `lib/core/services/question_report_service.dart`, `lib/features/profile/widgets/backup_restore_card.dart`), i:
   - Zastąp bezpośrednie sprawdzanie `Platform.isIOS` / `Platform.isAndroid` / `Platform.environment` nową fasadą `PlatformEnv`.
   - W `OfflineMediaManager`: w przeglądarce (`kIsWeb`) przełącz odtwarzanie i pobieranie na strumieniowanie zasobów przez `CacheManager` / przeglądarkowy HTTP cache bez wywoływania `getApplicationSupportDirectory()` i operacji na `dart:io File`.
   - W `BackupRestoreCard`: w przeglądarce (`kIsWeb`) obsłuż eksport/import JSON przez pobranie bajtów (`Uint8List`) w pamięci zamiast zapisu do tymczasowego pliku `dart:io`.
3. Zweryfikuj kompilację webową komendą `flutter analyze` oraz `flutter build web --release` (lub testem jednostkowym symulującym środowisko webowe).
4. Napisz test `test/core/platform_env_test.dart` weryfikujący działanie fasady i bezpieczny fallback usług w trybie Web.
```

---

### - [x] PROMPT 10: Webowy silnik multimediów egzaminacyjnych (`ExamMediaWebController`) bez opóźnień licznika

```text
ZADANIE:
Zoptymalizuj ładowanie i odtwarzanie filmów egzaminacyjnych MP4 oraz zdjęć 16:9 na ekranach nauki i egzaminu WORD (`lib/features/exam/exam_question_screen.dart` oraz `lib/ekranPytania.dart`) pod kątem przeglądarek na laptopach (`Flutter Web`) oraz urządzeń mobilnych.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Na prawdziwym egzaminie w WORD czas na zapoznanie się z pytaniem (20s) oraz czas na odpowiedź (15s) są ściśle powiązane z odtwarzaniem filmu:
   - W trakcie ładowania/buforowania pliku wideo z sieci (szczególnie w przeglądarce na laptopie) licznik czasu NIE może uciekać kursantowi, dopóki pierwsza klatka wideo nie jest gotowa!
2. Stwórz `ExamMediaPreloaderService` (`lib/features/exam/services/exam_media_preloader_service.dart`), który:
   - Podczas gdy kursant rozwiązuje pytanie nr `N`, w tle wstępnie buforuje zdjęcie lub metadane wideo dla pytań `N+1` oraz `N+2`.
   - Udostępnia czysty stan ładowania (`initializing`, `readyToPlay`, `playing`, `completed`, `fallbackImage`), z wyciszeniem audio (`setVolume(0)`) wymaganym przez politykę `Autoplay` przeglądarek Chrome/Safari/Edge!
3. Dodaj na odtwarzaczu wideo w trybie nauki oraz podglądu po egzaminie przycisk:
   - **„🔁 Odtwórz ponownie / Zwolnione tempo 0.5x”** — pozwala kursantowi (lub wykładowcy w OSK) obejrzeć kluczowy moment na skrzyżowaniu w zwolnionym tempie `0.5x` i zatrzymać klatkę ze znakiem drogowym!
4. Napisz test `test/features/exam/exam_media_preloader_test.dart` sprawdzający preloading kolejnych pytań i kontrolę prędkości `1.0x / 0.5x`.
```

---

### - [x] PROMPT 11: Architektura `DesktopAppScaffold` — profesjonalny lewy Sidebar na laptopy (`>= 1024px`)

```text
ZADANIE:
Stwórz w `lib/shared/layout/desktop_app_scaffold.dart` profesjonalny szkielet nawigacyjny typu Desktop/Web 16:9 i zintegruj go z główną powłoką aplikacji (`MainShellScreen` w `lib/core/router/app_router.dart`), tak aby na laptopach i monitorach (`szerokość >= 1024 px`) aplikacja wyglądała jak natywny system klasy Enterprise dla szkół jazdy.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Na ekranach mobilnych (`< 1024 px`) zachowaj obecny dolny pasek `NavigationBar` bez żadnych zmian w zachowaniu istniejących testów mobilnych.
2. Na ekranach szerokich (`>= 1024 px`, np. laptopy 1366x768, 1440x900, 1920x1080):
   - Wyświetl po lewej stronie stały, elegancki **Panel Boczny (`DesktopSidebar`, szerokość `272 px`)** zawierający:
     1. **Nagłówek z logotypem aplikacji oraz Co-Brandingiem Szkoły Jazdy (OSK)** (np. badge „Tryb Kursanta OSK” lub przycisk „Wpisz kod ze szkoły jazdy”).
     2. **Szybki przełącznik Kategorii Prawa Jazdy (`Kat. A | B | C | D | T`)** oraz flagi języka (`PL | EN | DE | UA`).
     3. **Główne pozycje menu:**
        - `Pulpit (Start)`
        - `Twój Kurs OSK (Przepustka do Auta)` *(nowa sekcja e-learningu)*
        - `Nauka Działami (22 działy)`
        - `Egzamin Państwowy WORD`
        - `Znaki Drogowe 1:1 & Symulator`
        - `Centrum Powtórek & Pułapki`
        - `Profil & Dokumenty OSK`
     4. **Mini-widżet na dole Sidebaru: „Status Przepustki do Auta”** z paskiem postępu (`% zaliczonej teorii`) i informacją o skrótach klawiszowych.
3. Główny obszar roboczy po prawej stronie Sidebaru ma płynnie wypełniać przestrzeń 16:9 z estetycznym marginesem i maksymalną szerokością kontenera `1440 px`.
4. Napisz test widżetowy `test/shared/layout/desktop_app_scaffold_test.dart` weryfikujący automatyczne przełączanie między układem mobilnym (`390x844`) a laptopowym (`1440x900`).
```

---

### - [x] PROMPT 12: Stanowisko Egzaminacyjne WORD 1:1 na Laptopy (`DesktopWordExamStationLayout`)

```text
ZADANIE:
Rozbuduj ekran egzaminu (`lib/features/exam/exam_question_screen.dart`) o dedykowany widok laptopowy 16:9 **`DesktopWordExamStationLayout`**, który na ekranach `>= 1024 px` odwzorowuje 1:1 układ monitora na państwowym egzaminie teoretycznym w WORD.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Na ekranach mobilnych (`< 1024 px`) zachowaj obecny układ pionowy.
2. Na ekranach laptopowych (`>= 1024 px`) uruchom dwukolumnowy układ bez przewijania (`100% wysokości okna 16:9`):
   - **Górny pasek statusu WORD:** Kategoria prawa jazdy (`Kategoria B`), licznik pytań **Część podstawowa (1..20 z 20)** oraz **Część specjalistyczna (1..12 z 12)**, wartość punktowa pytania (`Wartość punktowa: 3 pkt`), duży cyfrowy zegar odliczający czas na zapoznanie się / odpowiedź (`20s` / `15s` / `50s`) z paskiem postępu oraz przycisk **`Zakończ egzamin`**.
   - **Lewa kolumna (64% szerokości):** Duże okno multimedialne `16:9` (wideo lub fotografia sytuacyjna) oraz pod spodem pełna treść pytania czytelną czcionką (`22–24 px`).
   - **Prawa kolumna (36% szerokości):**
     - Panel wyboru odpowiedzi: duże, ergonomiczne kafelki **`TAK`** / **`NIE`** (dla pytań podstawowych) lub pionowe karty **`A`**, **`B`**, **`C`** (dla pytań specjalistycznych) z wyraźnym podświetleniem wybranej odpowiedzi.
     - Przycisk **`Następne pytanie ➔`** na dole prawej kolumny.
     - W trybie treningowym / po zakończeniu: przycisk **`✨ Zapytaj AI Instruktora`** oraz pasek powiązanych znaków drogowych 1:1 (`RelatedRoadSignsStrip`).
3. Napisz test widżetowy `test/features/exam/desktop_word_exam_station_test.dart` testujący pełny przepływ egzaminu na rozdzielczości laptopowej `1440x900`.
```

---

### - [x] PROMPT 13: Kontroler Klawiatury Fizycznej na Laptopach (`ExamKeyboardShortcutsController`)

```text
ZADANIE:
Dodaj pełną obsługę fizycznej klawiatury na laptopach i komputerach stacjonarnych w salach wykładowych OSK podczas rozwiązywania egzaminu WORD (`lib/features/exam/exam_question_screen.dart`) oraz nauki pytań (`lib/ekranPytania.dart`).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Stwórz `ExamKeyboardShortcutsController` / widżet `ExamKeyboardListener`, który przechwytuje zdarzenia `KeyDownEvent`:
   - W pytaniach **TAK / NIE**:
     - Klawisz `T`, `1` lub `ArrowLeft` -> zaznacza odpowiedź **TAK**,
     - Klawisz `N`, `2` lub `ArrowRight` -> zaznacza odpowiedź **NIE**.
   - W pytaniach **A / B / C**:
     - Klawisz `A` lub `1` -> zaznacza odpowiedź **A**,
     - Klawisz `B` lub `2` -> zaznacza odpowiedź **B**,
     - Klawisz `C` lub `3` -> zaznacza odpowiedź **C**.
   - Nawigacja i akcje:
     - `Space` (Spacja) lub `Enter` -> przechodzi do **Następnego pytania** (z zabezpieczeniem `debounce 350ms`, aby przytrzymanie Spacji nie przeskoczyło kilku pytań naraz!),
     - Klawisz `I` (w trybie nauki) -> otwiera/zamyka panel **„✨ Zapytaj AI Instruktora”**,
     - Klawisz `R` (w trybie nauki) -> odtwarza wideo ponownie.
2. Na szerokich ekranach (`>= 1024 px`) wyświetl na przyciskach odpowiedzi dyskretne oznaczenia klawiszy (np. badge `[T]`, `[N]`, `[A]`, `[B]`, `[C]`, `[Spacja ➔]`), aby kursant na laptopie od razu wiedział, że może zdawać klawiaturą.
3. Napisz test widżetowy `test/features/exam/exam_keyboard_shortcuts_test.dart` symulujący kliknięcia klawiszy `T`, `N`, `A`, `B`, `C` i `Space` za pomocą `tester.sendKeyDownEvent`.
```

---

### - [x] PROMPT 14: Desktopowy Dashboard Bento 16:9 (`dashboard_screen.dart`) z kartą „Przepustka do Auta”

```text
ZADANIE:
Zoptymalizuj główny ekran `lib/features/dashboard/dashboard_screen.dart` pod szerokie ekrany laptopów (`>= 1024 px`), tworząc układ Bento Grid 16:9 z nową kartą **„Twój Kurs OSK – Przepustka do Auta”**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Na ekranach mobilnych (`< 1024 px`) zachowaj obecny jednokolumnowy układ (wzbogacony o baner wejścia do *Kursu OSK*).
2. Na ekranach laptopowych (`>= 1024 px`) ułóż karty w nowoczesnej, wielokolumnowej siatce Bento (2/3 + 1/3 szerokości):
   - **Główny kafelek Hero (lewa góra):** Postęp w wybranej kategorii (`A/B/C/D/T`), licznik dni do egzaminu oraz przycisk szybkiego startu symulacji WORD.
   - **Kafelek „Przepustka do Auta – Kurs Teoretyczny OSK” (prawa góra):** pokazuje status 5 etapów wymaganych przed wejściem do samochodu szkoleniowego (`Moduły E-Wykładów: X/15`, `Top 100 Pułapek: X/100`, `Egzamin Wewnętrzny: Oczekuje / Zaliczony`) z przyciskiem *„Kontynuuj Moduł Wykładowy ➔”*.
   - **Dolny rząd Bento (3 równe kolumny):**
     1. *🔥 Top 100 Pułapek Egzaminacyjnych WORD*,
     2. *🛑 Znaki Drogowe 1:1 & Symulator Skrzyżowań*,
     3. *🚗 Pod Maską i Światła (Przygotowanie do placu manewrowego)*.
3. Na dole zachowaj widoczny baner z zastrzeżeniem prawnym i klikalnym linkiem `https://www.gov.pl/web/infrastruktura`.
4. Napisz test widżetowy `test/features/dashboard/desktop_dashboard_bento_test.dart`.
```

---

### - [x] PROMPT 15: Konfiguracja PWA & Desktop Web (`web/index.html`, `web/manifest.json`) dla sal wykładowych OSK

```text
ZADANIE:
Dopracuj warstwę `web/` (`web/index.html`, `web/manifest.json`), aby aplikacja uruchamiana w przeglądarce na laptopach kursantów oraz komputerach w biurach OSK działała jak błyskawiczna aplikacja desktopowa (PWA) z możliwością instalacji na pulpicie Windows / macOS.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Zaktualizuj `web/index.html`:
   - Ustaw polski tytuł: `Nauka Jazdy – Testy WORD 2026, E-Wykłady OSK i AI Instruktor`,
   - Dodaj meta-tagi SEO i OpenGraph,
   - Dodaj lekki, estetyczny ekran ładowania w czystym CSS (`#0B1220` z animowanym kołem kierownicy i napisem *„Ładowanie oficjalnej bazy pytań i modułów OSK…”*), który automatycznie znika po wyrenderowaniu pierwszej klatki Fluttera.
2. Zaktualizuj `web/manifest.json`:
   - `name`: `"Nauka Jazdy – Testy WORD 2026 & Platforma OSK"`,
   - `short_name`: `"Nauka Jazdy"`,
   - `display`: `"standalone"`,
   - `background_color`: `"#0B1220"`,
   - `theme_color`: `"#2563EB"`,
   - `orientation`: `"any"` (pełne wsparcie dla panoramy 16:9 na laptopach!).
3. Zweryfikuj poprawność plików w `web/` testem jednostkowym `test/core/web_manifest_config_test.dart`.
```

---

### - [x] PROMPT 16: Tryb „Stanowisko Egzaminacyjne w Biurze OSK (Kiosk Mode)” (`kiosk_exam_station_screen.dart`)

```text
ZADANIE:
Stwórz w `lib/features/osk/presentation/kiosk_exam_station_screen.dart` dedykowany tryb **„Stanowisko Egzaminacyjne w Biurze OSK (Kiosk Mode)”**, przeznaczony na laptopy stojące w sali wykładowej szkoły jazdy.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Jak działa ten tryb w prawdziwej szkole jazdy:
   - Właściciel/instruktor OSK włącza na laptopie w biurze *Tryb Stanowiska Egzaminacyjnego* i ustala 4-cyfrowy PIN instruktora (domyślnie lub w ustawieniach np. `1234`).
   - Ekran laptopa zostaje zablokowany na widoku powitalnym stanowiska egzaminacyjnego OSK (kursant nie może wyjść do ustawień ani wyczyścić bazy danych bez wpisania PIN-u instruktora).
2. Przepływ egzaminu na stanowisku:
   - Kursant siada przed laptopem w biurze OSK, wpisuje swoje **Imię i Nazwisko**, opcjonalnie **Numer PKK / Kod Kursanta** oraz wybiera kategorię prawa jazdy (`A`, `B`, `C`, `D`, `T`).
   - Kliknięcie **„Rozpocznij Oficjalny Egzamin Wewnętrzny (32 pytania)”** uruchamia państwowy symulator WORD 1:1 (20 pytań podstawowych + 12 specjalistycznych, próg 68/74 pkt).
   - Po zakończeniu egzaminu na ekranie wyświetla się oficjalny wynik (`POZYTYWNY / NEGATYWNY`, `XX / 74 pkt`), a wynik dopisuje się do lokalnego **Rejestru Egzaminów Wewnętrznych Biura OSK** (z możliwością natychmiastowego wygenerowania Protokołu Egzaminu Wewnętrznego do druku oraz przyciskiem *„Zakończ i przygotuj stanowisko dla kolejnego kursanta”*).
3. Dodaj ścieżkę `/osk/kiosk` w `app_router.dart` oraz wejście z zakładki Profil / Kurs OSK.
4. Napisz test widżetowy `test/features/osk/kiosk_exam_station_test.dart` sprawdzający wpisanie danych kursanta, blokadę PIN-em instruktora i zapis wyniku do rejestru stanowiska.
```

---

### - [ ] PROMPT 17: Architektura danych Kursu OSK (`OskCourseCurriculumModel`, `OskCourseRepository`) wg Rozporządzenia (30h lekcyjnych)

```text
ZADANIE:
Zaprojektuj i wdróż w `lib/features/osk/models/osk_course_models.dart` oraz `lib/features/osk/repositories/osk_course_repository.dart` kompletną warstwę danych dla **30-godzinnego Kursu Teoretycznego OSK** (30 godzin lekcyjnych po 45 minut = 1350 minut) zgodnego z Rozporządzeniem Ministra Infrastruktury w sprawie szkolenia osób ubiegających się o uprawnienia do kierowania pojazdami.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Modele danych (`osk_course_models.dart`):
   - `OskLessonSlide`:
     - `id`, `titlePl`, `bodyParagraphsPl`, `keyRuleHighlightPl` (złota zasada do zapamiętania),
     - `relatedSignCodes` (`List<String>` – kody oficjalnych znaków SVG wyświetlanych na slajdzie!),
     - `wordTrapWarningPl` (ostrzeżenie przed pułapką egzaminacyjną WORD z tego tematu),
     - `minimumReadSeconds` (`int` – minimalny wymagany czas nauki na tym slajdzie przed odblokowaniem przycisku „Dalej”, np. 20–45 sekund).
   - `OskModule`:
     - `moduleNumber` (`1..15`), `id`, `titlePl`, `subtitlePl`,
     - `legalHoursCount` (`int` – liczba godzin lekcyjnych 45-minutowych przypisanych do modułu, suma po 15 modułach = dokładnie **30 godzin lekcyjnych**!),
     - `relatedThematicCategoryIndices` (`List<int>` – powiązane indeksy z 22 działów pytań CSV `0..21`),
     - `slides` (`List<OskLessonSlide>`),
     - `passingQuizScorePercent` (`int`, domyślnie `80`).
   - `OskStudentCourseProgress`:
     - `studentFullName`, `pkkNumber`, `oskSchoolName`, `oskAccessCode`,
     - `completedSlideIds` (`Set<String>`),
     - `moduleQuizBestScores` (`Map<int, int>` – najlepszy wynik `%` z testu kontrolnego dla każdego modułu `1..15`),
     - `activeStudySecondsPerModule` (`Map<int, int>` – rzeczywiście przepracowany czas w sekundach),
     - `internalExamAttempts` (`List<OskInternalExamAttemptRecord>` – pełna historia podejść do egzaminu wewnętrznego z listą 32 pytań, punktacją `X/74` i datą).
2. Obliczeniowe właściwości modelu `OskStudentCourseProgress`:
   - `bool isModuleUnlocked(int moduleNumber)` — Moduł 1 jest zawsze odblokowany; Moduł `N` jest odblokowany tylko wtedy, gdy wszystkie slajdy Modułu `N-1` zostały przeczytane ORAZ test kontrolny Modułu `N-1` został zaliczony na `>= 80%`.
   - `bool get areAllModulesCompleted` — wszystkie 15 modułów zaliczone na `>= 80%`.
   - `bool isReadyForCarPracticalLessons({required int topTrapsMastered, required int unresolvedMistakesCount})` — zwraca `true` wyłącznie wtedy, gdy:
     1. Ukończono wszystkie 15 modułów wykładowych (`areAllModulesCompleted`),
     2. Zaliczono wymagany próg w *Top 100 Pułapek WORD*,
     3. Zdano *Oficjalny Egzamin Wewnętrzny Teoretyczny* z wynikiem `>= 68/74 pkt`.
3. `OskCourseRepository`: trwały zapis i odczyt postępów w `SharedPreferences` (JSON) z reaktywnym `ValueNotifier` / Riverpod `Notifier` gotowym do synchronizacji chmurowej.
4. Napisz test jednostkowy `test/features/osk/osk_course_repository_test.dart` weryfikujący sumę 30 godzin lekcyjnych, sekwencyjne odblokowywanie modułów `1..15` oraz warunki dopuszczenia do jazd w aucie.
```

---

### - [ ] PROMPT 18: Kompletna baza merytoryczna 15 Modułów Wykładowych OSK — Część 1 (Moduły 01–08)

```text
ZADANIE:
Stwórz w `lib/features/osk/data/osk_curriculum_part1_data.dart` bogatą, w 100% merytoryczną zawartość pierwszych **8 Modułów Wykładowych OSK (Moduły 01–08, łącznie 16 godzin lekcyjnych z 30)**, opracowaną ściśle na podstawie polskiego Prawa o ruchu drogowym (stan prawny 2026).

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE:
Każdy z modułów `01..08` musi zawierać **minimum 6 szczegółowych, konkretnych slajdów wykładowych** (`OskLessonSlide`) z prawdziwymi przepisami, wymiarami, odległościami, oficjalnymi kodami znaków SVG (`relatedSignCodes`) oraz pułapkami egzaminacyjnymi WORD (`wordTrapWarningPl`):
- **Moduł 01 (2h lekcyjne): Podstawowe pojęcia i hierarchia na drodze** (Uczestnik ruchu, kierujący, pieszy, droga, jezdnia, pas ruchu, pobocze, obszar zabudowany `D-42`, strefa zamieszkania `D-40`, strefa ruchu `D-52`, zasada ograniczonego zaufania art. 4 PoRD, 4-stopniowa hierarchia: 1. Policjant/kierujący ruchem → 2. Sygnalizacja świetlna → 3. Znaki drogowe → 4. Przepisy ogólne / prawa ręka).
- **Moduł 02 (2h lekcyjne): Znaki ostrzegawcze (`A`) i zakazu (`B`) w praktyce egzaminacyjnej** (Zasady ustawiania znaków `A`, odwoływanie zakazów przez skrzyżowanie vs znaki nieodwoływane przez skrzyżowanie, różnica `B-35` vs `B-36`, `B-21` vs `B-23`, `B-25` kogo dotyczy zakaz wyprzedzania).
- **Moduł 03 (2h lekcyjne): Znaki nakazu (`C`), informacyjne (`D`), kierunku (`E`) i poziome (`P`)** (Obowiązki przy `C-1..C-16`, linie `P-1..P-4`, powierzchnia wyłączona z ruchu `P-21`, tabliczki `T-6a/c` i `T-25a/b/c`).
- **Moduł 04 (2h lekcyjne): Skrzyżowania równorzędne i ze znakami pierwszeństwa** (Reguła prawej ręki, pierwszeństwo tramwaju na skrzyżowaniu równorzędnym vs ze znakami, łamane pierwszeństwo `D-1` + `T-6a`, ruch okrężny `C-12` z `A-7` oraz bez `A-7`).
- **Moduł 05 (2h lekcyjne): Sygnalizacja świetlna (`S-1..S-7`) i gesty policjanta** (Sygnalizator ogólny `S-1` vs kierunkowy `S-3` – bezkolizyjny skręt!, warunkowy skręt na zielonej strzałce `S-2` – obowiązek bezwzględnego zatrzymania przed sygnalizatorem!, postawa policjanta przodem/tyłem vs bokiem).
- **Moduł 06 (2h lekcyjne): Prędkość, hamowanie i bezpieczny odstęp** (Wszystkie limity prędkości w Polsce dla Kat. B, pojazdów z przyczepą, ciężarowych i motocykli; bezpieczny odstęp na autostradzie/ekspresowej = połowa prędkości w metrach, np. 120 km/h -> min. 60 m; droga reakcji + droga hamowania).
- **Moduł 07 (2h lekcyjne): Manewry na drodze – wyprzedzanie, omijanie, wymijanie, cofanie, zawracanie** (Kiedy wolno wyprzedzać z prawej strony w obszarze zabudowanym i poza nim – 2 vs 3 pasy w jednym kierunku; zakazy wyprzedzania przed wierzchołkiem wzniesienia, na zakręcie z `A-1/A-2`, na przejściu dla pieszych i przejeździe kolejowym; zakaz cofania w tunelu, na moście, wiadukcie, autostradzie i ekspresowej).
- **Moduł 08 (2h lekcyjne): Piesi, rowerzyści, hulajnogi elektryczne i UTO** (Obowiązki kierującego przed przejściem `D-6`, zakaz omijania pojazdu, który zatrzymał się przed przejściem, pieszy wchodzący na przejście, wyprzedzanie rowerzysty z odstępem min. 1 metra, przejazd dla rowerzystów `D-6a`).

WERYFIKACJA:
Napisz test `test/features/osk/osk_curriculum_part1_test.dart` weryfikujący, że każdy z modułów `01..08` ma min. 6 slajdów, poprawne kody znaków istniejące w `road_signs_pl.json` oraz sumę 16 godzin lekcyjnych.
```

---

### - [ ] PROMPT 19: Kompletna baza merytoryczna 15 Modułów Wykładowych OSK — Część 2 (Moduły 09–15)

```text
ZADANIE:
Stwórz w `lib/features/osk/data/osk_curriculum_part2_data.dart` zawartość pozostałych **7 Modułów Wykładowych OSK (Moduły 09–15, łącznie 14 godzin lekcyjnych z 30)**, tak aby cały kurs `01..15` dawał dokładnie **30 godzin lekcyjnych (1350 minut)**.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE:
Każdy z modułów `09..15` musi zawierać **minimum 6 szczegółowych slajdów wykładowych** (`OskLessonSlide`):
- **Moduł 09 (2h lekcyjne): Przejazdy kolejowe i ruch tramwajów** (Kategorie przejazdów, słupki wskaźnikowe `G-1a/b/c`, krzyż św. Andrzeja `G-3`/`G-4`, zakaz wjeżdżania za sygnalizator gdy czerwone światło jeszcze miga lub zapory nie podniosły się do końca, pierwszeństwo tramwaju wyjeżdżającego z zajezdni/pętli vs na skrzyżowaniu).
- **Moduł 10 (2h lekcyjne): Autostrady (`D-9`), drogi ekspresowe (`D-7`), tunele (`D-37`) i zatrzymanie awaryjne** (Kto nie może wjechać na autostradę, korytarz życia, zakaz holowania na autostradzie przez zwykłe pojazdy, trójkąt ostrzegawczy: na autostradzie/ekspresowej 100 m za pojazdem, poza obszarem zabudowanym 30–50 m, w obszarze zabudowanym tuż za pojazdem + światła awaryjne; odstęp w tunelu przy zatrzymaniu min. 5 m).
- **Moduł 11 (2h lekcyjne): Jazda w trudnych warunkach, światła zewnętrzne i holowanie** (Kiedy używać świateł do jazdy dziennej, mijania, drogowych, przeciwmgłowych przednich i tylnych – tylne przeciwmgłowe tylko gdy widoczność spadnie poniżej 50 metrów!; zasady holowania: lina 4–6 m przy połączeniu giętkim, sztywny hol do 3 m, prędkość holowania 30 km/h w zabudowanym i 60 km/h poza).
- **Moduł 12 (2h lekcyjne): Budowa pojazdu, czynności kontrolno-obsługowe pod maską i światła (Zadanie 1 na placu WORD)** (Dokładny przebieg pierwszego zadania na egzaminie praktycznym w WORD: sprawdzenie poziomu oleju silnikowego, płynu chłodzącego, płynu hamulcowego, płynu do spryskiwaczy, sygnału dźwiękowego oraz wszystkich 9 rodzajów świateł zewnętrznych, minimalna głębokość bieżnika opony 1,6 mm, gaśnica ABC i trójkąt).
- **Moduł 13 (2h lekcyjne): Pierwsza pomoc przedmedyczna i algorytm RKO (BLS)** (Bezpieczeństwo ratownika, numery alarmowe 112/999, ocena przytomności i oddechu przez 10 sekund metodą wzrok-słuch-czucie, resuscytacja krążeniowo-oddechowa **30 uciśnięć klatki piersiowej na głębokość 5–6 cm w tempie 100–120/min : 2 oddechy ratownicze**, u dzieci 5 wdechów wstępnych, pozycja bezpieczna ustalona, zdejmowanie kasku motocykliście tylko w razie braku oddechu, tamowanie krwotoków).
- **Moduł 14 (2h lekcyjne): Technika kierowania, fizyka jazdy (ABS/ESP) i Eco-Driving** (Hamowanie awaryjne z systemem ABS, podsterowność vs nadsterowność, zjawisko aquaplaningu, martwe pole w lusterkach, hamowanie silnikiem = 0,0 l/100 km zużycia paliwa, optymalne obroty zmiany biegów).
- **Moduł 15 (2h lekcyjne): Obowiązki kierowcy, dokumenty, badania techniczne, alkohol i punkty karne** (Stężenie alkoholu we krwi: `0,2‰ – 0,5‰` stan po użyciu alkoholu = wykroczenie; `powyżej 0,5‰` stan nietrzeźwości = przestępstwo!; okresy badań technicznych nowego auta `3 lata -> 2 lata -> co 1 rok`, limit punktów karnych dla młodego kierowcy **20 pkt w pierwszym roku** vs 24 pkt dla pozostałych, obowiązkowe ubezpieczenie OC).

WERYFIKACJA:
Połącz Część 1 i Część 2 w `OskCourseCurriculumCatalog.allModules` (dokładnie 15 modułów = 30 godzin lekcyjnych, >90 bogatych slajdów wykładowych) i napisz test `test/features/osk/osk_curriculum_complete_test.dart`.
```

---

### - [ ] PROMPT 20: Silnik `OskStudyTimerService` (Anti-Skip Smart Timer & Activity Tracker wg art. 23 ustawy)

```text
ZADANIE:
Stwórz w `lib/features/osk/services/osk_study_timer_service.dart` serwis nadzorujący rzeczywisty czas nauki kursanta (`OskStudyTimerService`), wymagany przez przepisy o nadzorze OSK nad e-learningiem (art. 23 ust. 3 ustawy o kierujących pojazdami).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. **Zabezpieczenie przed „przeklikaniem” slajdów (Slide Minimum Timer):**
   - Każdy slajd wykładowy ma `minimumReadSeconds` (np. 15–30 s).
   - Przycisk przejścia do nieukończonego jeszcze slajdu pokazuje odliczanie (np. *„Zapoznaj się z wykładem (pozostało 12 s)…”*).
   - Jeśli slajd był już wcześniej ukończony przez kursanta, może on swobodnie wracać i przechodzić dalej bez czekania!
2. **Wykrywanie bezczynności i ukrycia okna (Anti-Idle & Lifecycle Guard):**
   - Każda interakcja kursanta (ruch myszką na laptopie, przewinięcie, kliknięcie, naciśnięcie klawisza, odtwarzanie lektora) resetuje zegar bezczynności.
   - Jeśli przez `90 sekund` nie ma żadnej aktywności kursanta ALBO aplikacja/karta przeglądarki przejdzie w tło (`AppLifecycleState.paused` / `hidden`), naliczanie czasu nauki automatycznie się zatrzymuje i wyświetla baner *„Nauka wstrzymana z powodu braku aktywności – kliknij, aby kontynuować”*.
3. **Wstrzykiwalny zegar (`Clock`) i konfiguracja dla testów:**
   - Umożliw wstrzyknięcie przyrostu czasu (`tick(Duration)`), aby testy jednostkowe i widżetowe mogły błyskawicznie przetestować odliczanie slajdu i wykrywanie bezczynności bez realnego czekania.
4. Napisz test jednostkowy `test/features/osk/osk_study_timer_service_test.dart` weryfikujący blokadę przeklikania slajdu, odblokowanie po upływie wymaganego czasu, brak blokady dla już zaliczonego slajdu oraz pauzę przy bezczynności >90s.
```

---

### - [ ] PROMPT 21: Odtwarzacz E-Wykładów `OskLecturePlayerScreen` (Slajdy + Znaki SVG 1:1 + Lektor + AI Instruktor)

```text
ZADANIE:
Stwórz w `lib/features/osk/presentation/osk_lecture_player_screen.dart` nowoczesny ekran odtwarzacza e-wykładów **`OskLecturePlayerScreen`**, działający zarówno na laptopach (16:9), jak i na telefonach.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Interfejs `OskLecturePlayerScreen`:
   - **Górny pasek:** Numer i tytuł modułu (np. *„Moduł 04 z 15: Skrzyżowania i pierwszeństwo”*), pasek postępu slajdów (`Slajd 3 z 7`), licznik przepracowanego czasu w module oraz przycisk listy wszystkich slajdów modułu.
   - **Karta Główna Wykładu:**
     - Wyraźny nagłówek slajdu i czytelnie sformatowane akapity merytoryczne,
     - **Interaktywna sekcja „Znaki z tego wykładu”:** wyświetla oficjalne wektorowe tarcze znaków SVG (`RoadSignBadge` z klikalnym powiększeniem 1:1) przypisanych do slajdu (`slide.relatedSignCodes`),
     - **Wyróżniona ramka „💡 Złota Zasada na Egzamin”** (`slide.keyRuleHighlightPl`),
     - **Ostrzegawcza ramka „⚠️ Pułapka WORD”** (`slide.wordTrapWarningPl`).
   - **Dolny pasek sterowania:**
     - Przycisk **„✨ Dopytaj AI Instruktora o ten slajd”** — otwiera `AiInstructorSheet` z kontekstem bieżącego wykładu, dzięki czemu kursant może zadać dowolne pytanie do omawianego przepisu!
     - Przycisk **`⬅ Poprzedni slajd`** oraz przycisk **`Następny slajd ➔`** (lub na ostatnim slajdzie: **`Rozpocznij Test Zaliczeniowy Modułu ➔`**), zintegrowany z `OskStudyTimerService` (obsługa skrótów klawiszowych `ArrowLeft` / `ArrowRight` na laptopie).
2. Napisz test widżetowy `test/features/osk/osk_lecture_player_screen_test.dart` sprawdzający przechodzenie przez slajdy modułu, wyświetlanie oficjalnych znaków i przejście do testu zaliczeniowego.
```

---

### - [ ] PROMPT 22: Bramki Modułowe `OskModuleCheckpointQuizScreen` (Test zaliczeniowy min. 80% po każdym module)

```text
ZADANIE:
Stwórz w `lib/features/osk/presentation/osk_module_checkpoint_quiz_screen.dart` ekran **Testu Kontrolnego Modułu (`OskModuleCheckpointQuizScreen`)**, który weryfikuje wiedzę kursanta po zakończeniu wykładu każdego z 15 modułów i po uzyskaniu minimum **80% poprawnych odpowiedzi** odblokowuje kolejny moduł.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dobór pytań do testu kontrolnego modułu:
   - Serwis pobiera **10 pytań z oficjalnej bazy Ministerstwa (`QuestionRepository`)** należących do działów tematycznych przypisanych do danego modułu (`module.relatedThematicCategoryIndices`), priorytetyzując pytania, w których kursant wcześniej popełnił błąd lub których jeszcze nie rozwiązywał.
2. Przebieg testu kontrolnego:
   - Kursant odpowiada na 10 pytań (z obsługą klawiatury `T/N`, `A/B/C` na laptopie).
   - Po każdym pytaniu widzi od razu, czy odpowiedział dobrze, wraz z oficjalnymi znakami (`RelatedRoadSignsStrip`) i możliwością kliknięcia *„✨ Zapytaj AI Instruktora”*.
3. Ekran podsumowania testu kontrolnego:
   - Jeśli wynik `>= 80%` (8, 9 lub 10 na 10):
     - Zapisuje zaliczenie modułu w `OskCourseRepository`,
     - Wyświetla ekran sukcesu **„🎉 Moduł X Zaliczony! Odblokowano Moduł X+1”** z przyciskiem przejścia prosto do kolejnego modułu.
   - Jeśli wynik `< 80%`:
     - Pokazuje dokładną listę pytań, w których kursant popełnił błąd, wraz z wyjaśnieniami oraz przyciskiem **„Spróbuj ponownie z nowym zestawem pytań”** lub **„Wróć do slajdów wykładu”**.
4. Napisz test widżetowy `test/features/osk/osk_module_checkpoint_quiz_test.dart` weryfikujący zarówno przypadek niezaliczenia (`< 80%` – kolejny moduł pozostaje zablokowany), jak i zaliczenia (`>= 80%` – kolejny moduł zostaje odblokowany).
```

---

### - [ ] PROMPT 23: Główny ekran ścieżki `OskCourseRoadmapScreen` („Twój Kurs OSK – Przepustka do Auta”)

```text
ZADANIE:
Stwórz w `lib/features/osk/presentation/osk_course_roadmap_screen.dart` główny ekran ścieżki szkoleniowej **`OskCourseRoadmapScreen` („Twój Kurs OSK – Przepustka do Auta”)** i dodaj go do nawigacji (`app_router.dart`, `DesktopAppScaffold` oraz `DashboardScreen`).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Ekran stanowi kompletny, uporządkowany panel kursanta szkoły jazdy i składa się z:
   - **Karty Nagłówkowej „Status Dopuszczenia do Jazd Praktycznych”:**
     - Pokazuje imię i nazwisko kursanta, nazwę jego szkoły jazdy (jeśli podpięto kod OSK, z przyciskiem *„Wpisz / Zmień dane kursanta i kod OSK”*), łączny czas nauki (`XX h XX min / 30 h lekcyjnych`) oraz aktualny status:
       - 🟠 *„W TRAKCIE SZKOLENIA TEORETYCZNEGO – Ukończ poniższe etapy, aby rozpocząć jazdy w aucie”*, ALBO
       - 🟢 *„TEORIA ZALICZONA (EGZAMIN WEWNĘTRZNY ZDANY) – MOŻESZ WSIĄŚĆ DO AUTA!”* + przycisk pobrania **Protokołu Egzaminu Wewnętrznego dla Instruktora**.
   - **Wizualnej Mapy 4 Obowiązkowych Etapów (Stepper / Oś postępu):**
     - **ETAP 1: 15 Modułów E-Wykładów (30 godzin lekcyjnych)** — interaktywna lista wszystkich 15 modułów z ikoną kłódki (zablokowany), zegara (w trakcie) lub zielonego checka (`Zaliczony • Quiz: 90%`).
     - **ETAP 2: Obowiązkowy Trening „Top 100 Pułapek Egzaminacyjnych WORD”** — pasek postępu zaliczonych pułapek z bezpośrednim przyciskiem przejścia do modułu Pułapek.
     - **ETAP 3: Wyczyszczenie Błędów w Centrum Powtórek** — pokazuje liczbę zaległych błędnych pytań i przycisk *„Wyczyść błędy przed egzaminem wewnętrznym”*.
     - **ETAP 4: Oficjalny Egzamin Wewnętrzny Teoretyczny OSK (min. 68/74 pkt)** — przycisk uruchomienia oficjalnego egzaminu wewnętrznego oraz historia dotychczasowych podejść.
2. Napisz test widżetowy `test/features/osk/osk_course_roadmap_screen_test.dart`.
```

---

### - [ ] PROMPT 24: Silnik Oficjalnego Egzaminu Wewnętrznego OSK (`OskInternalExamService` & `OskInternalExamScreen`)

```text
ZADANIE:
Stwórz w `lib/features/osk/services/osk_internal_exam_service.dart` oraz `lib/features/osk/presentation/osk_internal_exam_screen.dart` kompletny moduł przeprowadzania **Oficjalnego Egzaminu Wewnętrznego Teoretycznego OSK** zgodnie z wymogami Ustawy o kierujących pojazdami.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Warunki uruchomienia Egzaminu Wewnętrznego:
   - Domyślnie kursant odblokowuje Egzamin Wewnętrzny po zaliczeniu 15 modułów wykładowych, *LUB* instruktor może odblokować egzamin natychmiast za pomocą **Kodu / PIN-u Instruktora** (dla kursantów po wykładach stacjonarnych na sali).
   - Przed startem kursant potwierdza swoje **Imię i Nazwisko** oraz opcjonalnie **Numer PKK (20 cyfr)** i **Nazwę Szkoły Jazdy (OSK)**, które znajdą się na oficjalnym protokole.
2. Rygor państwowy egzaminu:
   - Generator losuje 32 pytania (`WordExamGenerator`: 20 podstawowych za 3/2/1 pkt + 12 specjalistycznych za 3/2/1 pkt, suma 74 pkt, próg zaliczenia **68/74 pkt**).
   - W trakcie egzaminu wewnętrznego wyłączone są wszelkie podpowiedzi oraz AI Instruktor.
   - Każde z 32 pytań jest rejestrowane w obiekcie `OskInternalExamAttemptRecord` wraz z: `questionId`, `officialQuestionCode`, `pointsValue (1/2/3)`, `selectedAnswer`, `correctAnswer`, `isCorrect`, `timeSpentSeconds`.
3. Zakończenie i zapis wyniku:
   - Po 32. pytaniu (lub kliknięciu „Zakończ egzamin”) wynik jest trwale zapisywany w `OskCourseRepository`.
   - Jeśli wynik `>= 68/74 pkt`, status kursanta zmienia się na **🟢 „EGZAMIN WEWNĘTRZNY ZALICZONY – DOPUSZCZONY DO JAZD PRAKTYCZNYCH”**, a na ekranie pojawia się przycisk **„📄 Wygeneruj Oficjalny Protokół Egzaminu Wewnętrznego (dla OSK i Starostwa)”** oraz **„📊 Raport Diagnostyczny AI dla Twojego Instruktora Jazdy”**.
4. Napisz test jednostkowy i widżetowy `test/features/osk/osk_internal_exam_test.dart`.
```

---

### - [ ] PROMPT 25: Generator Oficjalnego Protokołu Egzaminu Wewnętrznego i Raportu dla Instruktora (`OskExamProtocolScreen`)

```text
ZADANIE:
Stwórz w `lib/features/osk/services/osk_exam_protocol_generator.dart` oraz `lib/features/osk/presentation/osk_exam_protocol_screen.dart` generator **Oficjalnego Protokołu Egzaminu Wewnętrznego Teoretycznego (Arkusz A4 dla OSK / Starostwa)** wraz z **Raportem Diagnostycznym AI dla Instruktora Jazdy Praktycznej**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. **Oficjalny Protokół Egzaminu Wewnętrznego (Widok Dokumentu A4 + Eksport / Udostępnianie / Druk):**
   - Nagłówek urzędowy dokumentacji OSK: *„PROTOKÓŁ PRZEPROWADZENIA CZĘŚCI TEORETYCZNEJ EGZAMINU WEWNĘTRZNEGO (zgodnie z art. 23 ust. 2 pkt 4 oraz ust. 4a Ustawy z dnia 5 stycznia 2011 r. o kierujących pojazdami)”*.
   - Sekcja I — Dane Ośrodka i Osoby Szkolonej: Nazwa OSK, Imię i Nazwisko kursanta, Numer PKK, Kategoria prawa jazdy (`A/B/C/D/T`), Data i godzina rozpoczęcia oraz zakończenia egzaminu, Unikalny Identyfikator Protokołu (np. `OSK-2026-XXXXXX` + suma kontrolna).
   - Sekcja II — Podsumowanie Szkolenia Teoretycznego (E-Learning): potwierdzenie zaliczenia 15 modułów tematycznych (30 godzin lekcyjnych) ze średnim wynikiem testów kontrolnych.
   - Sekcja III — Wynik Egzaminu Wewnętrznego:
     - Uzyskana liczba punktów: **`XX / 74 pkt`** (wymagane min. 68 pkt),
     - Część podstawowa (pytania 1–20): `X / 20 poprawnych`,
     - Część specjalistyczna (pytania 21–32): `Y / 12 poprawnych`,
     - Wynik końcowy: **`POZYTYWNY – Osoba szkolona może rozpocząć część praktyczną szkolenia (jazdy)`** (lub `NEGATYWNY`).
   - Sekcja IV — Wykaz wszystkich 32 wylosowanych pytań (Tabela: Lp. 1..32, Nr pytania, Część P/S, Waga 3/2/1 pkt, Odpowiedź kursanta, Odpowiedź prawidłowa, Status ✓/✗).
   - Sekcja V — Miejsca na podpis Osoby Szkolonej oraz podpis i pieczęć Instruktora / Wykładowcy Przeprowadzającego Egzamin.
2. **„Raport Diagnostyczny AI dla Instruktora przed 1. Jazdą w Mieście” (Absolutny Killer-Feature B2B):**
   - Na podstawie wszystkich odpowiedzi kursanta w e-kursie i na egzaminie wewnętrznym generuje dla instruktora jazdy konkretne podsumowanie:
     - *Mocne strony kursanta* (np. bezbłędna znajomość znaków zakazu i prędkości),
     - *Obszary wymagające szczególnej uwagi podczas pierwszych jazd w ruchu miejskim* (np. „Kursant popełnił błędy w pytaniach o skrzyżowania z łamanym pierwszeństwem `T-6a` oraz warunkowy skręt na sygnalizatorze `S-2` – przećwicz to na pierwszych 2 godzinach jazd!”).
3. Funkcje eksportu:
   - Kopiowanie / Udostępnianie pełnego protokołu (`SharePlus`), eksport do pliku HTML/A4 gotowego do bezpośredniego wydruku (`Ctrl+P` / `Cmd+P` w przeglądarce na laptopie OSK) lub wysyłki e-mailem do biura szkoły jazdy.
4. Napisz test jednostkowy i widżetowy `test/features/osk/osk_exam_protocol_test.dart` weryfikujący kompletność wszystkich 5 sekcji protokołu, tabeli 32 pytań oraz raportu diagnostycznego dla instruktora.
```

---

## 📊 Tablica Postępu — Paczka 2 (Prompty 26–50)

### BLOK D: System Kodów Szkół Jazdy (`OSK-XXXX-XXXX`), Konta Kursantów, Synchronizacja Telefon ↔ Laptop & Co-Branding
- [ ] **PROMPT 26:** Architektura kont i synchronizacji wielourządzeniowej (`OskCloudAuthService` & `OskCloudSyncService`) — hybrydowy model *Offline-First + Cloud Sync* z bezstratnym łączeniem postępów (CRDT Merge-by-Max-Progress)
- [ ] **PROMPT 27:** Silnik Kodów Dostępowych i Voucherów OSK (`OskVoucherService` & `OskVoucherRedeemSheet`) — aktywacja kodu ze szkoły jazdy (`OSK-<SZKOŁA>-<KOD>`), automatyczne odblokowanie PRO na 90/180 dni i przypięcie do OSK
- [ ] **PROMPT 28:** System Co-Brandingu / White-Label Szkoły Jazdy (`OskSchoolBrandingModel` & `OskSchoolHeaderBanner`) — wyświetlanie logo, nazwy, miasta, nr rejestru OSK i kontaktu do instruktora w całej aplikacji kursanta
- [ ] **PROMPT 29:** Błyskawiczne Parowanie Telefon ↔ Laptop (`OskCrossDevicePairingService` & `OskDeviceSyncScreen`) — przenoszenie i synchronizacja pełnego postępu kursanta w 3 sekundy za pomocą 6-cyfrowego kodu parowania / kodu QR
- [ ] **PROMPT 30:** Rozszerzenie `SubscriptionService` o uprawnienia B2B (`EntitlementSource.oskSchoolVoucher`) — pełna zgodność z Apple App Store Guideline 3.1.3(a) i Google Play dla kodów szkoleniowych OSK
- [ ] **PROMPT 31:** Wielojęzyczny Tryb Szkolenia Obcokrajowców w OSK (`OskForeignStudentBilingualHelper` — `PL + UA / EN / DE`) — dwujęzyczny podgląd wykładu i słownik 120 kluczowych pojęć egzaminacyjnych WORD
- [ ] **PROMPT 32:** Elektroniczna Karta Przeprowadzonych Zajęć Teoretycznych i Praktycznych (`OskStudentTrainingCardScreen`) — cyfrowy odpowiednik urzędowej karty zajęć kursanta (30h teorii + 30h praktyki)
- [ ] **PROMPT 33:** Cyfrowa „Przepustka do Auta” z Kodem Weryfikacyjnym dla Instruktora (`OskCarPassQrScreen`) — ekran weryfikacyjny z podpisem kryptograficznym pokazywany instruktorowi przed pierwszą jazdą w „L-ce”

### BLOK E: Panel Administracyjny Właściciela i Instruktora OSK (Web Dashboard 16:9 w Przeglądarce)
- [ ] **PROMPT 34:** Architektura i autoryzacja Panelu Administracyjnego OSK (`OskAdminPortalScreen` & `OskInstructorAuthController` pod `/osk-admin`) + tryb „1-Click Live Demo z 25 Kursantami” na spotkania sprzedażowe
- [ ] **PROMPT 35:** Centrum Dowodzenia OSK — Tabela Kursantów Na Żywo (`OskAdminStudentsRosterView`) z filtrami gotowości do jazd, alarmami nieaktywności (`>7 dni`) i wyszukiwarką PKK
- [ ] **PROMPT 36:** Karta Rentgena Wiedzy Kursanta w Panelu Instruktora (`OskAdminStudentDetailDrawer`) — pełny podgląd godzin nauki, wyników 15 modułów, najczęstszych błędów i zdalnego odblokowania egzaminu wewnętrznego
- [ ] **PROMPT 37:** Generator i Menedżer Pakietów Kodów dla Kursantów (`OskAdminVoucherGeneratorView`) — hurtowe generowanie paczek kodów (10/30/50/100 szt.), przypisywanie kategorii `A/B/C/D/T` i śledzenie aktywacji
- [ ] **PROMPT 38:** Generator Wizytówek / Kart Startowych z Kodem QR do Druku A4 w Biurze OSK (`OskVoucherPrintSheetGenerator`) — gotowy arkusz A4 (8 kart na stronę) do wręczenia kursantom przy zapisie na kurs
- [ ] **PROMPT 39:** Analityka Zdawalności Szkoły Jazdy i Symulator Rankingu Starostwa (`OskAdminPassRateAnalyticsView`) — mapa cieplna najtrudniejszych działów w szkole i prognoza oficjalnej zdawalności WORD
- [ ] **PROMPT 40:** Zarządzanie Grupami Kursowymi i Harmonogramem Wykładów (`OskAdminCourseGroupsView`) — ewidencja grup szkoleniowych i harmonogramu zajęć wymagana przez przepisy o nadzorze nad OSK
- [ ] **PROMPT 41:** System Zdalnych Zadań Domowych od Instruktora (`OskInstructorAssignmentsService`) — zlecanie kursantowi celowanych pakietów pytań (np. „25 pytań z rond i łamanego pierwszeństwa przed jutrzejszą jazdą”)
- [ ] **PROMPT 42:** Eksporter Teczki Kontrolnej dla Starostwa (`OskStarostwoAuditExportService`) — zbiorczy eksport protokołów egzaminów wewnętrznych, rejestru godzin e-learningu i kart zajęć za wybrany okres

### BLOK F: Moduły Praktyczne B2B (Plac WORD, Pierwsza Pomoc, Sprzedaż Samoobsługowa B2B dla Szkół i Testy E2E)
- [ ] **PROMPT 43:** Interaktywny Symulator Placu Manewrowego WORD (`OskManeuveringYardSimulatorScreen`) — wizualny trening „Rękawa” (łuku), wzniesienia („górki”), punktów odniesienia w lusterkach oraz Tabeli 12 błędów przerywających egzamin
- [ ] **PROMPT 44:** Interaktywny Trener Pierwszej Pomocy Przedmedycznej i Metronom RKO 30:2 (`OskFirstAidInteractiveTrainerScreen`) — symulator wypadku drogowego i metronom 110 BPM do ćwiczeń na fantomie w sali OSK
- [ ] **PROMPT 45:** Integracja Dziennika 30 Godzin Jazd Praktycznych z Panelem Instruktora (`OskPracticalLessonsChecklistService`) — ocena opanowania 20 obowiązkowych zadań egzaminacyjnych w ruchu miejskim i egzamin wewnętrzny praktyczny
- [ ] **PROMPT 46:** Ekran Prezentacji B2B dla Właścicieli Szkół Jazdy + Kalkulator Oszczędności OSK (`OskB2bSalesPitchDemoScreen`) — porównanie kosztów z konkurencją i odbiór 10 darmowych kodów testowych przez szkołę
- [ ] **PROMPT 47:** Samoobsługowy Generator Zamówień Pakietów Kodów, Faktur/Rachunków B2B oraz Umowy Powierzenia RODO (`OskB2bOrderAndInvoicingService`) dla właścicieli OSK
- [ ] **PROMPT 48:** Strażnik Rzetelności Egzaminu Wewnętrznego (`OskExamIntegrityGuardService`) — wykrywanie opuszczenia okna przeglądarki / przełączenia karty podczas egzaminu wewnętrznego i zapis w protokole
- [ ] **PROMPT 49:** Kompletny Test Integracyjny E2E Ścieżki B2B (`test/e2e/osk_b2b_journey_test.dart`) — od wygenerowania kodu przez kierownika OSK, przez zaliczenie kursu na laptopie, po protokół dla Starostwa
- [ ] **PROMPT 50:** Finalny Audyt Produkcyjny Web + Mobile B2B (`Release Readiness & Performance Benchmark`) — optymalizacja czasu startu, skrótów klawiszowych, 4 języków i 100% zielonych testów

---

## 🛠️ SZCZEGÓŁOWE SPECYFIKACJE PROMPTÓW — PACZKA 2 (26–50)

---

### - [ ] PROMPT 26: Architektura kont i synchronizacji wielourządzeniowej (`OskCloudAuthService` & `OskCloudSyncService`)

```text
ZADANIE:
Stwórz w `lib/features/osk/services/osk_cloud_auth_service.dart` oraz `lib/features/osk/services/osk_cloud_sync_service.dart` kompletną architekturę kont kursantów i instruktorów oraz dwukierunkowej synchronizacji postępów w modelu **Offline-First + Cloud Sync (CRDT Merge-by-Max-Progress)**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. **Dwa tryby działania bez psucia obecnego UX B2C:**
   - **Użytkownik indywidualny (Domyślny – B2C):** korzysta z aplikacji bez wymogu rejestracji i logowania (dokładnie jak dotychczas w App Store / Google Play).
   - **Kursant Szkoły Jazdy / Użytkownik Web (B2B2C):** może zalogować się kodem ze szkoły jazdy (`OSK-XXXX-XXXX`), adresem e-mail + kodem PIN/hasłem lub 6-cyfrowym kodem parowania urządzeń.
2. **Algorytm bezstratnego scalania postępów (`OskProgressMerger` — CRDT Merge-by-Max-Progress):**
   - Gdy kursant rozwiązywał testy na telefonie offline w autobusie, a wieczorem otworzył laptopa w domu, synchronizacja NIGDY nie nadpisuje nowszych postępów starszymi, lecz wykonuje matematyczne złączenie zbiorów (`Union & Max`):
     - `completedSlideIds`: suma zbiorów (`local.union(remote)`),
     - `moduleQuizBestScores`: dla każdego modułu `1..15` wybierany jest wyższy wynik `math.max(localScore, remoteScore)`,
     - `activeStudySecondsPerModule`: wybierana jest większa wartość przepracowanych sekund dla każdego modułu,
     - `answeredQuestions / masteredQuestions / favorites`: suma postępów z zachowaniem najnowszej odpowiedzi wg znacznika czasu `updatedAtMs`,
     - `internalExamAttempts`: złączenie list podejść po unikalnym `attemptId`.
3. **Abstrakcja Transportu Chmurowego (`OskCloudBackendAdapter`):**
   - Zdefiniuj czysty interfejs `OskCloudBackendAdapter` z dwiema gotowymi implementacjami:
     1. `RestJsonOskCloudBackendAdapter` (komunikacja HTTPS JSON + lokalna kolejka retry przy braku internetu `pendingSyncQueue`),
     2. `LocalSharedStorageOskCloudAdapter` (współdzielona pamięć lokalna + eksport/import podpisanego tokenu stanu, działający natychmiast offline oraz w testach bez zewnętrznego serwera).
4. Napisz test jednostkowy `test/features/osk/osk_cloud_sync_merger_test.dart` weryfikujący bezstratne scalanie postępów między dwoma urządzeniami (Telefon Offline + Laptop Online).
```

---

### - [ ] PROMPT 27: Silnik Kodów Dostępowych i Voucherów OSK (`OskVoucherService` & `OskVoucherRedeemSheet`)

```text
ZADANIE:
Stwórz w `lib/features/osk/services/osk_voucher_service.dart` oraz `lib/features/osk/presentation/osk_voucher_redeem_sheet.dart` kompletny system aktywacji **Kodów Szkół Jazdy (Voucherów OSK)**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. **Struktura i kryptograficzna walidacja Kodu OSK:**
   - Format kodu przyjazny do przepisania z kartki lub zeskanowania:
     `OSK-<KOD_SZKOŁY>-<KATEGORIA><WAŻNOŚĆ>-<SUMA_KONTROLNA>` (np. `OSK-AUTOSTART-B90-7K4M` lub krótki format `OSK-2026-XXXX`).
   - `OskVoucherService` potrafi:
     - Zweryfikować poprawność formatu i sumy kontrolnej CRC/HMAC kodu nawet bez połączenia z internetem (Offline Verification) oraz przez adapter chmurowy,
     - Odczytać zakodowane w voucherze parametry:
       - `schoolId` oraz nazwa szkoły jazdy (np. `OSK Auto-Start`),
       - `licenseCategory` (`LicenseCategory.b`, `a`, `c`, `d`, `t`),
       - `durationDays` (`30`, `90`, `180` lub `365` dni dostępu PRO + Kurs OSK),
       - `unlockedFeatures`: pełny dostęp PRO (wszystkie 22 działy, nielimitowane egzaminy WORD, AI Instruktor, Top 100 Pułapek, Tryb Offline oraz 15 Modułów E-Wykładów i Egzamin Wewnętrzny OSK).
2. **Interfejs aktywacji kodu (`OskVoucherRedeemSheet`):**
   - Dostępny z:
     1. Ekranu Onboarding („Masz kod ze swojej szkoły jazdy? Wpisz go tutaj”),
     2. Ekranu głównego `DashboardScreen` / lewego Sidebaru na laptopie,
     3. Ekranu `PaywallScreen` („Posiadasz kod ze szkoły jazdy OSK?”),
     4. Zakładki `Profil`.
   - Automatyczne formatowanie wpisywanego kodu wielkimi literami z myślnikami, pole na **Imię i Nazwisko kursanta** oraz opcjonalny **Numer PKK**, które zostaną powiązane z tym kodem w Panelu Szkoły Jazdy.
   - Po poprawnej aktywacji: efekt konfetti / haptyki, natychmiastowe przełączenie kategorii prawa jazdy na tę z kodu, odblokowanie PRO na `durationDays` dni oraz wyświetlenie powitania z logotypem szkoły jazdy!
3. Napisz test jednostkowy i widżetowy `test/features/osk/osk_voucher_redeem_test.dart` sprawdzający generowanie kodu, walidację sumy kontrolnej, odrzucanie błędnych/wygasłych kodów oraz odblokowanie PRO po aktywacji.
```

---

### - [ ] PROMPT 28: System Co-Brandingu / White-Label Szkoły Jazdy (`OskSchoolBrandingModel` & `OskSchoolHeaderBanner`)

```text
ZADANIE:
Stwórz w `lib/features/osk/models/osk_school_branding_model.dart` oraz `lib/features/osk/widgets/osk_school_header_banner.dart` system **Co-Brandingu (White-Label)**, dzięki któremu po wpisaniu kodu ze szkoły jazdy aplikacja na telefonie i laptopie kursanta wyświetla oficjalną identyfikację wizualną jego Ośrodka Szkolenia Kierowców.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Model `OskSchoolBrandingModel`:
   - `schoolId`, `schoolName` (np. `"OSK Auto-Start Szkolenie Kierowców"`),
   - `city` (np. `"Wrocław"`),
   - `oskRegistryNumber` (numer w rejestrze przedsiębiorców prowadzących OSK, np. `"00421464P"`),
   - `phoneNumber`, `email`, `websiteUrl`, `address`,
   - `leadInstructorName` (np. `"mgr inż. Piotr Nowak"`),
   - `accentColorHex` (kolor przewodni szkoły) oraz `logoInitials` / `logoUrl`.
2. Widżet `OskSchoolHeaderBanner`:
   - Gdy kursant ma aktywny kod szkoły jazdy, wyświetla na górze `DashboardScreen`, w lewym `DesktopSidebar` oraz na ekranie `OskCourseRoadmapScreen` elegancką kartę partnerską szkoły:
     - Herb / inicjały lub logo szkoły jazdy, nazwa OSK, miasto i status *„Aktywny Pakiet Kursanta PRO (ważny jeszcze X dni)”*,
     - Szybkie przyciski akcji:
       - **„📞 Kontakt z biurem / instruktorem OSK”**,
       - **„🚗 Twój postęp do wejścia do auta: X%”**,
       - **„📄 Pokaż Przepustkę do Auta / Protokół”**.
3. Wbuduj katalog predefiniowanych profili demonstracyjnych szkół jazdy + możliwość zdefiniowania własnego brandingu dowolnej szkoły jazdy w Panelu Administracyjnym OSK (zapisywanego również w kodzie vouchera!).
4. Napisz test widżetowy `test/features/osk/osk_school_branding_test.dart`.
```

---

### - [ ] PROMPT 29: Błyskawiczne Parowanie Telefon ↔ Laptop (`OskCrossDevicePairingService` & `OskDeviceSyncScreen`)

```text
ZADANIE:
Stwórz w `lib/features/osk/services/osk_cross_device_pairing_service.dart` oraz `lib/features/osk/presentation/osk_device_sync_screen.dart` mechanizm **Błyskawicznego Parowania i Przenoszenia Postępów Telefon ↔ Laptop**, który pozwala kursantowi w 3 sekundy przenieść cały stan nauki między iPhonem/Androidem a przeglądarką na laptopie.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dlaczego to kluczowe dla kursantów OSK:
   - Kursant rozwiązuje pytania na telefonie w drodze do szkoły/pracy, a w domu siada do laptopa, żeby wygodnie przerobić wykłady na dużym ekranie 16:9, po czym idzie do biura OSK zdać egzamin wewnętrzny.
2. Dwa komplementarne tryby synchronizacji na ekranie `OskDeviceSyncScreen`:
   - **Tryb 1: Szybki Kod Parowania / Token Synchronizacji (`OSK-SYNC-...`):**
     - Generuje skompresowany (`gzip + base64url` z podpisem integralności SHA-256) pakiet zawierający kompletny stan kursanta: aktywny kod szkoły jazdy, zaliczone moduły `1..15`, czas nauki, historię egzaminów wewnętrznych, opanowane pytania, błędy i ulubione.
     - Kursant może jednym kliknięciem skopiować Kod Synchronizacji / Plik Stanu lub wyświetlić go jako czytelny **Kod QR na ekranie** (własny wektorowy renderer QR `CustomPainter` bez ciężkich zależności zewnętrznych!) i wkleić na drugim urządzeniu.
   - **Tryb 2: Synchronizacja w Chmurze po Kodzie Kursanta OSK (`OskCloudSyncService`):**
     - Automatyczna synchronizacja w tle przy starcie aplikacji, po zakończeniu modułu wykładowego oraz po zakończeniu egzaminu wewnętrznego, z przyciskiem *„🔄 Synchronizuj teraz (Ostatnia synchronizacja: przed chwilą)”*.
3. Po odebraniu danych na drugim urządzeniu wywoływany jest `OskProgressMerger` (CRDT Merge-by-Max-Progress z Promptu 26), dzięki czemu żadne urządzenie nigdy nie traci postępów.
4. Napisz test jednostkowy i widżetowy `test/features/osk/osk_cross_device_pairing_test.dart` sprawdzający pełny cykl: eksport stanu z urządzenia A → modyfikacja na urządzeniu B → scalenie stanów bez utraty danych.
```

---

### - [ ] PROMPT 30: Rozszerzenie `SubscriptionService` o uprawnienia B2B (`EntitlementSource.oskSchoolVoucher`)

```text
ZADANIE:
Zintegruj w `lib/features/paywall/services/subscription_service.dart` obsługę pakietów szkoleniowych OSK (`OskVoucherService`), tak aby aktywny kod ze szkoły jazdy odblokowywał pełne uprawnienia PRO na czas trwania kursu (`90 / 180 dni`), przy zachowaniu 100% zgodności z wytycznymi Apple App Store i Google Play.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dodaj w `SubscriptionState` oraz `SubscriptionService`:
   - `enum EntitlementSource { none, storeIap, oskSchoolVoucher, developerSimulation }`,
   - Pole `final EntitlementSource entitlementSource;`,
   - Pole `final String? activeOskSchoolName;`,
   - Pole `final DateTime? oskVoucherExpiresAt;`.
2. Logika priorytetów i wygasania w `SubscriptionService`:
   - Jeśli użytkownik kupił subskrypcję / Lifetime przez App Store lub Google Play (`storeIap`), ma status `isProUser = true`.
   - Jeśli użytkownik aktywował ważny kod ze szkoły jazdy (`oskSchoolVoucher`), którego data ważności `oskVoucherExpiresAt` jeszcze nie minęła (`_clock().isBefore(oskVoucherExpiresAt)`), ma również `isProUser = true` (odblokowane wszystkie 22 działy, nielimitowane egzaminy, AI Instruktor, Top 100 Pułapek, Offline oraz Kurs OSK)!
   - Gdy `syncEntitlementsFromStore()` odpytuje StoreKit 2 / Google Play i sklep zwraca brak zakupu IAP, `SubscriptionService` **NIE zabiera** statusu PRO, jeśli użytkownik posiada ważny, niewygasły pakiet `EntitlementSource.oskSchoolVoucher`!
   - Jeśli natomiast pakiet `oskSchoolVoucher` wygasł (minęło np. 90 dni od rozpoczęcia kursu) i użytkownik nie ma zakupu IAP w sklepie, status PRO automatycznie wygasa, a aplikacja proponuje przedłużenie dostępu lub zakup PRO.
3. Na ekranie `PaywallScreen` (`lib/features/paywall/paywall_screen.dart`):
   - W wersji Web (`kIsWeb`) lub po kliknięciu linku w stopce („Masz kod dostępu ze swojej szkoły jazdy OSK?”) otwieraj `OskVoucherRedeemSheet`.
4. Napisz test jednostkowy `test/features/paywall/osk_voucher_entitlement_test.dart` weryfikujący, że ważny kod OSK utrzymuje status PRO nawet gdy `syncEntitlementsFromStore()` ze sklepu IAP zwraca `activePlan: null`, oraz że po upływie 90 dni kod OSK poprawnie wygasa.
```

---

### - [ ] PROMPT 31: Wielojęzyczny Tryb Szkolenia Obcokrajowców w OSK (`OskForeignStudentBilingualHelper` — `PL + UA / EN / DE`)

```text
ZADANIE:
Stwórz w `lib/features/osk/services/osk_foreign_student_bilingual_helper.dart` oraz `lib/features/osk/presentation/osk_legal_glossary_screen.dart` specjalistyczny moduł dla obcokrajowców szkolących się w polskich szkołach jazdy (`Ukraiński`, `Angielski`, `Niemiecki`).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dlaczego szkoły jazdy za to zapłacą:
   - W polskich OSK około 20–30% kursantów to obcokrajowcy (głównie z Ukrainy oraz osoby anglo- i niemieckojęzyczne). Nawet jeśli zdają teorię w WORD po ukraińsku, angielsku lub niemiecku, to **napisy na polskich znakach drogowych (np. `Koniec`, `Nie dotyczy`, `Strefa`, `Wyjazd z budowy`) oraz komendy egzaminatora na egzaminie praktycznym w WORD są wyłącznie po polsku!**
2. Stwórz **Interaktywny Słownik 100 Kluczowych Pojęć i Komend Egzaminatora WORD (`OskLegalGlossaryScreen`)** w 4 językach (`PL ↔ UA / EN / DE`) podzielony na 4 sekcje:
   - *1. Napisy na polskich tabliczkach pod znakami (`T-*`)* (np. „Nie dotyczy…”, „W godz. 8:00–18:00”, „Za wyjątkiem mieszkańców”, „Droga wewnętrzna”, „Strefa ruchu”),
   - *2. Komendy Egzaminatora podczas egzaminu praktycznego w WORD* (np. „Proszę przygotować pojazd do jazdy”, „Proszę włączyć światła drogowe / przeciwmgłowe”, „Na najbliższym skrzyżowaniu proszę skręcić w lewo”, „Proszę zawrócić z wykorzystaniem infrastruktury drogowej”, „Proszę wykonać parkowanie skośne / prostopadłe / równoległe”, „Hamowanie we wskazanym miejscu”),
   - *3. Trudne pojęcia z kodeksu drogowego* (np. „Skrzyżowanie równorzędne”, „Droga z pierwszeństwem łamanym”, „Warunkowy skręt na zielonej strzałce”, „Wymijanie vs Omijanie vs Wyprzedzanie”, „Zatrzymanie vs Postój”),
   - *4. Nazwy płynów i elementów pod maską po polsku* (wymagane na placu manewrowym WORD!).
3. W odtwarzaczu e-wykładów (`OskLecturePlayerScreen`) dodaj przełącznik **„🌐 Tryb Dwujęzyczny (Polski + Twój język)”**, który wyświetla kluczowe zasady i podpowiedzi równolegle po polsku i w wybranym języku obcym (`EN/DE/UA`), oraz przycisk odsłuchania polskiej wymowy komendy egzaminatora (TTS).
4. Napisz test jednostkowy i widżetowy `test/features/osk/osk_foreign_student_glossary_test.dart`.
```

---

### - [ ] PROMPT 32: Elektroniczna Karta Przeprowadzonych Zajęć Teoretycznych i Praktycznych (`OskStudentTrainingCardScreen`)

```text
ZADANIE:
Stwórz w `lib/features/osk/presentation/osk_student_training_card_screen.dart` ekran **Elektronicznej Karty Przeprowadzonych Zajęć Kursanta**, odwzorowujący urzędową strukturę *Karty Przeprowadzonych Zajęć* prowadzonej przez każdy Ośrodek Szkolenia Kierowców w Polsce.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Ekran agreguje w jednym oficjalnym widoku (na telefonie i laptopie) cały przebieg kursu:
   - **Dane Nagłówkowe Karty:** Imię i nazwisko osoby szkolonej, Numer PKK, Kategoria prawa jazdy (`A/B/C/D/T`), Nazwa OSK, Data rozpoczęcia szkolenia.
   - **Część I: Zajęcia Teoretyczne (30 godzin lekcyjnych po 45 min):**
     - Tabela wszystkich 15 modułów tematycznych z datą zaliczenia, liczbą godzin lekcyjnych (`2h`), rzeczywiście przepracowanym czasem w systemie, wynikiem testu kontrolnego (`%`) oraz statusem (`ZALICZONO / W TRAKCIE`).
   - **Część II: Nauka Udzielania Pierwszej Pomocy (4 godziny lekcyjne):**
     - Status zaliczenia modułu teoretycznego pierwszej pomocy i ćwiczeń RKO 30:2.
   - **Część III: Zajęcia Praktyczne (30 godzin zegarowych jazd – zintegrowane z `DrivingLessonsRepository`):**
     - Podsumowanie wyjeżdżonych godzin z instruktorem (`X / 30 h`), w tym obowiązkowe godziny na placu manewrowym, w ruchu miejskim oraz poza obszarem zabudowanym / na drogach o podwyższonej prędkości.
   - **Część IV: Egzamin Wewnętrzny (Teoretyczny i Praktyczny):**
     - Data, wynik punktowy części teoretycznej (`XX / 74 pkt`), status części praktycznej oraz przycisk eksportu pełnej karty do wydruku A4.
2. Dodaj wejście do `OskStudentTrainingCardScreen` z ekranu `OskCourseRoadmapScreen` oraz z zakładki `Profil`.
3. Napisz test widżetowy `test/features/osk/osk_student_training_card_test.dart`.
```

---

### - [ ] PROMPT 33: Cyfrowa „Przepustka do Auta” z Kodem Weryfikacyjnym dla Instruktora (`OskCarPassQrScreen`)

```text
ZADANIE:
Stwórz w `lib/features/osk/presentation/osk_car_pass_qr_screen.dart` ekran **Cyfrowej Przepustki do Auta („Car Ready Pass”)**, który kursant po zaliczeniu teorii i egzaminu wewnętrznego pokazuje instruktorowi na ekranie telefonu przed pierwszą jazdą w samochodzie szkoleniowym.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Wygląd i zabezpieczenia przeciw podrobieniu (jak bilet lotniczy Apple Wallet / mObywatel):
   - **Animowany hologram / pulsujący zegar czasu rzeczywistego** z bieżącą datą i godziną co do sekundy (dzięki czemu instruktor od razu widzi, że to nie jest zrzut ekranu sprzed roku ani przerobiony obrazek!).
   - **Status Główny:**
     - Gdy warunki są spełnione: zielona tarcza **„🟢 DOPUSZCZONY DO JAZD PRAKTYCZNYCH – TEORIA ZALICZONA”**,
     - Gdy warunki nie są jeszcze spełnione: pomarańczowa tarcza **„🟠 SZKOLENIE TEORETYCZNE W TOKU – BRAKUJE X ETAPÓW”** z dokładną listą, co jeszcze kursant musi dokończyć.
   - **Kluczowe metryki na karcie przepustki:**
     - Imię i Nazwisko kursanta + Kategoria (`Kat. B`),
     - Nazwa Szkoły Jazdy (`OSK`),
     - E-Wykłady: `15 / 15 modułów (30h lekcyjnych)`,
     - Top 100 Pułapek WORD: `Zaliczono`,
     - Egzamin Wewnętrzny Teoretyczny: **`XX / 74 pkt (ZDANY)`** wraz z datą i numerem protokołu,
     - Wektorowy Kod Weryfikacyjny QR + 8-znakowy Hash Weryfikacyjny SHA-256.
   - **Sekcja na dole karty: „Wskazówka AI dla Instruktora na 1. jazdę”** — 3 najważniejsze zagadnienia drogowe, na które instruktor powinien zwrócić uwagę temu kursantowi podczas pierwszej jazdy w mieście.
2. Napisz test widżetowy `test/features/osk/osk_car_pass_qr_screen_test.dart` sprawdzający oba stany (przed zaliczeniem i po zaliczeniu egzaminu wewnętrznego).
```

---

### - [ ] PROMPT 34: Architektura i autoryzacja Panelu Administracyjnego OSK (`OskAdminPortalScreen` pod `/osk-admin`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/presentation/osk_admin_portal_screen.dart` oraz `lib/features/osk_admin/services/osk_admin_state_service.dart` główny **Panel Administracyjny dla Właściciela i Instruktora Szkoły Jazdy (OSK Admin Portal 16:9)** dostępny pod ścieżką `/osk-admin` (oraz z poziomu Profilu / Sidebaru na laptopie).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. **Tryb Logowania Instruktora + Tryb „1-Click Live Demo (25 Kursantów)”:**
   - Właściciel szkoły lub instruktor loguje się swoim kodem ośrodka i PIN-em/hasłem, *ALBO*
   - Może jednym kliknięciem uruchomić **„🚀 Tryb Prezentacji Na Żywo (Demo OSK z 25 realistycznymi kursantami)”** — ładuje kompletną, realistyczną bazę 25 polskich i zagranicznych kursantów na różnych etapach kursu (część już zdała egzamin wewnętrzny na 72/74 pkt, część utknęła na Module 7, część ma jutro pierwszą jazdę, część nie logowała się od 9 dni). Dzięki temu podczas spotkania z właścicielem szkoły jazdy możesz w 5 sekund pokazać pełną moc systemu na żywych wykresach i tabelach!
2. **Układ `OskAdminPortalScreen` (Desktop-First 16:9 z pełną responsywnością na tablet/telefon):**
   - Górny pasek administracyjny z danymi szkoły jazdy (Nazwa OSK, Numer rejestru OSK, Liczba aktywnych kursantów, Liczba wolnych kodów, przycisk *„+ Wygeneruj Kody dla Kursantów”* oraz *„📄 Eksport dla Starostwa”*).
   - 6 kart KPI na górze:
     1. *Aktywni kursanci ogółem*,
     2. *🟢 Gotowi do wejścia do auta (Teoria zdana)*,
     3. *🟡 W trakcie modułów e-learningu*,
     4. *🔴 Wymagają interwencji (brak aktywności >7 dni lub oblany egzamin wewnętrzny)*,
     5. *Średni wynik egzaminu wewnętrznego w szkole (`XX.X / 74 pkt`)*,
     6. *Prognozowana zdawalność szkoły w WORD (`XX%`)*.
   - Pasek zakładek roboczych Panelu OSK:
     - `1. Kursanci (Lista i Postępy)`
     - `2. Kody Dostępu & Druk Kart QR`
     - `3. Grupy Kursowe & Harmonogram`
     - `4. Analityka Zdawalności & Pułapki Szkoły`
     - `5. Dokumentacja i Protokoły dla Starostwa`
     - `6. Ustawienia Brandingu Szkoły (White-Label)`
3. Napisz test widżetowy `test/features/osk_admin/osk_admin_portal_screen_test.dart` weryfikujący działanie Panelu OSK, kart KPI i trybu Demo z 25 kursantami.
```

---

### - [ ] PROMPT 35: Centrum Dowodzenia OSK — Tabela Kursantów Na Żywo (`OskAdminStudentsRosterView`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/presentation/views/osk_admin_students_roster_view.dart` interaktywną tabelę i system zarządzania kursantami szkoły jazdy (**Centrum Dowodzenia Kursantami OSK**).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Funkcje tabeli kursantów (`OskAdminStudentsRosterView`):
   - **Szybkie filtry pigułkowe (Chips):**
     - `Wszyscy (N)`,
     - `🟢 Dopuszczony do jazd (Teoria zdana)`,
     - `🎯 Gotowi do Egzaminu Wewnętrznego (15/15 modułów)`,
     - `⏳ W trakcie e-wykładów`,
     - `⚠️ Brak aktywności > 7 dni`,
     - `🌍 Kursanci obcojęzyczni (UA/EN/DE)`.
   - **Wyszukiwarka na żywo:** po imieniu, nazwisku, numerze PKK, kodzie dostępu lub grupie kursowej.
   - **Sortowanie kolumn:** po postępie modułów (`%`), czasie spędzonym na nauce (`h min`), wyniku egzaminu wewnętrznego (`X/74`), dacie ostatniej aktywności.
   - **Wiersz każdego kursanta prezentuje:**
     - Imię, nazwisko, kategorię (`Kat. B`), flagę języka nauki (`PL/UA/EN/DE`), numer PKK,
     - Pasek postępu e-wykładów (`X / 15 modułów` + przepracowany czas `XXh XXm`),
     - Pasek opanowania *Top 100 Pułapek WORD* (`X / 100`),
     - Najlepszy wynik Egzaminu Wewnętrznego (`71/74 pkt – POZYTYWNY` / `62/74 pkt – NEGATYWNY` / `Brak podejścia`),
     - Badge decyzji: **`🟢 MOŻE WSIĄŚĆ DO AUTA`** lub **`🟠 WYMAGA TEORII`**,
     - Przyciski szybkich akcji: *„Szczegóły / Rentgen”*, *„Protokół A4”*, *„Wyślij zadanie”*.
   - **Dodawanie nowego kursanta ręcznie przez biuro OSK:** formularz *„+ Dodaj kursanta i przypisz kod”*.
2. Napisz test widżetowy `test/features/osk_admin/osk_admin_students_roster_test.dart` sprawdzający filtrowanie, wyszukiwanie po nazwisku/PKK i dodawanie nowego kursanta.
```

---

### - [ ] PROMPT 36: Karta Rentgena Wiedzy Kursanta w Panelu Instruktora (`OskAdminStudentDetailDrawer`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/presentation/widgets/osk_admin_student_detail_drawer.dart` szczegółowy panel diagnostyczny konkretnego kursanta (**„Rentgen Wiedzy Kursanta dla Instruktora”**), otwierany po kliknięciu w dowolnego kursanta w Panelu OSK.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Zawartość panelu szczegółowego kursanta:
   - **Podsumowanie Statusu i Danych PKK:** Imię, nazwisko, telefon, nr PKK, przypisany instruktor prowadzący, kod aktywacyjny, data ważności pakietu.
   - **Raport AI dla Instruktora przed Jazdą w Mieście:**
     - Automatycznie wygenerowana ramka dla instruktora jazdy: *„Na co uważać z tym kursantem w ruchu miejskim”* (np. słabe wyniki w działach: *Pierwszeństwo na skrzyżowaniach*, *Sygnalizacja świetlna S-2*, *Przejazdy kolejowe* wraz z konkretną rekomendacją na pierwsze godziny za kierownicą).
   - **Szczegółowy Wykaz 15 Modułów E-Wykładów:**
     - Lista wszystkich 15 modułów z dokładnym czasem spędzonym przez kursanta w każdym module i wynikiem procentowym testu kontrolnego.
   - **Historia Egzaminów Wewnętrznych:**
     - Lista wszystkich podejść kursanta z datą, czasem trwania, wynikiem `XX/74 pkt` i przyciskiem otwarcia pełnego **Protokołu Egzaminu Wewnętrznego A4** (`OskExamProtocolScreen`).
   - **Akcje Instruktora (Przyciski sterujące):**
     1. *„🔓 Odblokuj Egzamin Wewnętrzny (tryb stacjonarny / eksternistyczny)”*,
     2. *„✅ Zatwierdź dopuszczenie do jazd praktycznych”*,
     3. *„📚 Zleć celowaną pracę domową z najsłabszych działów”*,
     4. *„📄 Pobierz Protokół Egzaminu Wewnętrznego i Kartę Zajęć (A4)”*.
2. Napisz test widżetowy `test/features/osk_admin/osk_admin_student_detail_test.dart`.
```

---

### - [ ] PROMPT 37: Generator i Menedżer Pakietów Kodów dla Kursantów (`OskAdminVoucherGeneratorView`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/presentation/views/osk_admin_voucher_generator_view.dart` kompletny moduł hurtowego generowania i zarządzania kodami dostępowymi dla kursantów szkoły jazdy.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. **Kreator Nowej Puli Kodów (Batch Voucher Generator):**
   - Właściciel szkoły jazdy wybiera:
     - Liczbę kodów do wygenerowania (`1`, `5`, `10`, `25`, `50`, `100` szt.),
     - Domyślną kategorię prawa jazdy (`Kat. B`, `Kat. A`, `Kat. C`, `Kat. D`, `Kat. T`),
     - Okres ważności od momentu aktywacji przez kursanta (`90 dni – Standard`, `180 dni – Rozszerzony`, `365 dni – VIP`),
     - Opcjonalne przypisanie do grupy kursowej (np. *„Kurs Czerwiec 2026”*).
   - Kliknięcie **„Wygeneruj Pakiety Kodów PRO”** natychmiast tworzy unikalne, podpisane kryptograficznie kody w formacie `OSK-<SKRÓT_SZKOŁY>-<KAT><DNI>-<KOD>` i zapisuje je w bazie szkoły.
2. **Tabela i Filtrowanie Kodów:**
   - Filtry: `Wszystkie`, `🟢 Wolne (do rozdania kursantom)`, `🔵 Aktywne (w użyciu)`, `⚪ Wygasłe`.
   - Szybkie kopiowanie pojedynczego kodu jednym kliknięciem (*„Skopiuj kod i wiadomość SMS/WhatsApp dla kursanta”* — kopiuje gotową wiadomość: *„Witaj w OSK Auto-Start! Twój kod dostępu do aplikacji Nauka Jazdy PRO (E-wykłady, Testy WORD 2026 i AI Instruktor) to: OSK-...”*).
   - Eksport listy kodów do CSV / schowka oraz bezpośrednie przejście do druku kart A4 z kodami QR.
3. Napisz test jednostkowy i widżetowy `test/features/osk_admin/osk_admin_voucher_generator_test.dart`.
```

---

### - [ ] PROMPT 38: Generator Wizytówek / Kart Startowych z Kodem QR do Druku A4 w Biurze OSK (`OskVoucherPrintSheetGenerator`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/services/osk_voucher_print_sheet_generator.dart` oraz `lib/features/osk_admin/presentation/views/osk_voucher_print_preview_screen.dart` generator **Arkuszy A4 z Kartami Startowymi dla Kursantów (z Kodami QR)**, które biuro szkoły jazdy drukuje na zwykłej drukarce i wręcza kursantom przy zapisie na kurs.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dlaczego właściciele szkół jazdy to pokochają:
   - Zamiast kupować drogie plastikowe zdrapki od *ZdamyTo* czy *Grupy Image* i czekać na kuriera, właściciel szkoły jazdy klika w Twoim panelu **„🖨️ Wydrukuj Karty Startowe dla Kursantów (Arkusz A4)”** i w 10 sekund drukuje na zwykłej drukarce biurowej eleganckie karty z własnym logo!
2. Wygląd pojedynczej Karty Startowej Kursanta (układ 2x4 = 8 kart na stronę A4 z liniami cięcia nożyczkami):
   - Nagłówek z nazwą i numerem telefonu Szkoły Jazdy (`Co-Branding OSK`),
   - Tytuł: **„TWÓJ PAKIET KURSANTA PRO – E-WYKŁADY, TESTY WORD 2026 & AI INSTRUKTOR”**,
   - Duży, wyraźny indywidualny kod dostępu w ramce (np. **`OSK-AUTOSTART-B90-7K4M`**),
   - Wektorowy **Kod QR** (rysowany natywnie przez `CustomPainter` + w wygenerowanym HTML/SVG do druku!),
   - Prosta instrukcja 3 kroków dla kursanta:
     1. *Pobierz aplikację „Nauka Jazdy – Testy i Wiedza” (iPhone / Android) lub otwórz na laptopie*,
     2. *Kliknij „Mam kod ze szkoły jazdy” i wpisz powyższy kod*,
     3. *Ukończ moduły teoretyczne i zdaj Egzamin Wewnętrzny, aby rozpocząć jazdy w aucie!*
   - Miejsce na wpisanie długopisem imienia i nazwiska kursanta oraz daty wydania.
3. Ekran `OskVoucherPrintPreviewScreen` wyświetla podgląd arkusza A4 na żywo w aplikacji oraz umożliwia eksport/wydruk pełnego arkusza HTML/SVG A4 (`@media print`).
4. Napisz test jednostkowy i widżetowy `test/features/osk_admin/osk_voucher_print_sheet_test.dart`.
```

---

### - [ ] PROMPT 39: Analityka Zdawalności Szkoły Jazdy i Symulator Rankingu Starostwa (`OskAdminPassRateAnalyticsView`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/presentation/views/osk_admin_pass_rate_analytics_view.dart` zaawansowany moduł analityczny dla kierownika i wykładowców szkoły jazdy: **„Analityka Zdawalności OSK & Mapa Cieplna Błędów Kursantów”**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. **Symulator Pozycji Szkoły w Rankingu Zdawalności Starostwa:**
   - Oblicza aktualny wskaźnik zdawalności pierwszego podejścia kursantów szkoły oraz pokazuje, jak włączenie obowiązkowej bramki *„Top 100 Pułapek WORD + Egzamin Wewnętrzny 68/74”* podnosi przewidywaną zdawalność państwową w WORD (np. ze średniej krajowej ~52% do >86%).
2. **Mapa Cieplna 22 Działów Tematycznych w Szkole (`SchoolWeaknessHeatmap`):**
   - Pokazuje wykładowcy dokładnie, w których z 22 działów kursanci JEGO szkoły popełniają najwięcej błędów w tym miesiącu (np. *1. Pierwszeństwo na skrzyżowaniach – 34% błędów*, *2. Sygnalizacja świetlna i kierujący ruchem – 28% błędów*, *3. Znaki zakazu B-35/B-36 – 22% błędów*).
   - Przy każdym dziale znajduje się przycisk **„📽️ Otwórz ten temat na Tablicy Wykładowcy 16:9”** oraz **„📨 Wyślij wszystkim aktywnym kursantom pakiet powtórkowy z tego działu”**!
3. **Top 10 Pytań, na których najczęściej wykładają się kursanci tej szkoły:**
   - Lista konkretnych pytań z bazy Ministerstwa z odsetkiem błędnych odpowiedzi w danym OSK i bezpośrednim podglądem wyjaśnienia AI Instruktora.
4. Napisz test widżetowy `test/features/osk_admin/osk_admin_pass_rate_analytics_test.dart`.
```

---

### - [ ] PROMPT 40: Zarządzanie Grupami Kursowymi i Harmonogramem Wykładów (`OskAdminCourseGroupsView`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/presentation/views/osk_admin_course_groups_view.dart` moduł **Zarządzania Grupami Kursowymi i Harmonogramem Zajęć Teoretycznych**, wymagany przez przepisy o prowadzeniu dokumentacji szkoleniowej w OSK.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Model `OskCourseGroupModel`:
   - `groupId`, `groupName` (np. `"Kurs Kat. B – Grupa Wieczorowa (Listopad 2026)"`),
   - `licenseCategory` (`A/B/C/D/T`),
   - `trainingMode` (`Stacjonarno-Hybrydowy`, `E-Learning pod nadzorem OSK`, `Eksternistyczny – po teorii w WORD`),
   - `lecturerName` (imię i nazwisko wykładowcy prowadzącego),
   - `startDate`, `plannedEndDate`,
   - `studentIds` (`List<String>`),
   - `scheduleSessions` (harmonogram 15 spotkań / bloków tematycznych po 2 godziny lekcyjne = 30h z datami i przypisanymi modułami `01..15`).
2. Funkcje widoku `OskAdminCourseGroupsView`:
   - Tworzenie nowej grupy kursowej z automatycznym wygenerowaniem harmonogramu 30 godzin lekcyjnych (15 bloków po 2h) na wybrane dni tygodnia,
   - Podgląd średniego postępu całej grupy (`Średni postęp grupy: 74% • Egzamin wewnętrzny zdało: 14 z 18 osób`),
   - Jednym kliknięciem wygenerowanie paczki kodów dostępowych dla całej grupy oraz wydruk **Harmonogramu Zajęć Teoretycznych Grupy (A4 dla Starostwa)**.
3. Napisz test widżetowy `test/features/osk_admin/osk_admin_course_groups_test.dart`.
```

---

### - [ ] PROMPT 41: System Zdalnych Zadań Domowych od Instruktora (`OskInstructorAssignmentsService`)

```text
ZADANIE:
Stwórz w `lib/features/osk/services/osk_instructor_assignments_service.dart` oraz widżecie `OskAssignedHomeworkCard` system **Zdalnych Zadań Treningowych od Instruktora Jazdy**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Scenariusz z życia szkoły jazdy (1 000 000% przewagi nad konkurencją):
   - Instruktor kończy 4. godzinę jazdy z kursantem w mieście. Widzi, że kursant gubił się na skrzyżowaniach z ruchem okrężnym (rondach) oraz przy warunkowym skręcie na strzałce `S-2`.
   - Instruktor klika w Panelu Instruktora przy nazwisku kursanta **„📚 Zleć zadanie przed kolejną jazdą”** i wybiera gotowy szablon (lub dowolny dział):
     1. *„Skrzyżowania z pierwszeństwem łamanym i ronda (20 pytań)”*,
     2. *„Sygnalizacja świetlna S-1, S-2, S-3 i kierujący ruchem (20 pytań)”*,
     3. *„Znaki zakazu zatrzymywania B-35/B-36 i manewry w mieście (20 pytań)”*,
     4. *„Zmiana pasa ruchu, wyprzedzanie i prędkości (20 pytań)”*,
     5. *„Czynności pod maską i światła przed egzaminem na placu (15 pytań)”*.
2. Widok u kursanta (na telefonie i laptopie):
   - Na samej górze `DashboardScreen` oraz `OskCourseRoadmapScreen` pojawia się wyróżniona karta **„🎯 Zadanie od Twojego Instruktora (Piotr Nowak)”** z terminem wykonania, notatką od instruktora i przyciskiem **„Rozwiąż zadanie teraz (0/20)”**.
   - Po rozwiązaniu zadania status w Panelu Instruktora automatycznie zmienia się na **`✅ Wykonano (Wynik: 19/20 – 95%)`**.
3. Napisz test jednostkowy i widżetowy `test/features/osk/osk_instructor_assignments_test.dart`.
```

---

### - [ ] PROMPT 42: Eksporter Teczki Kontrolnej dla Starostwa (`OskStarostwoAuditExportService`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/services/osk_starostwo_audit_export_service.dart` oraz widoku `OskAdminAuditDocsView` narzędzie do błyskawicznego generowania **Kompletnej Dokumentacji Kontrolnej dla Starostwa / Wydziału Komunikacji**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Co kontroluje Starostwo w Ośrodku Szkolenia Kierowców:
   - Harmonogramy i ewidencję zajęć teoretycznych (w tym czas trwania e-learningu),
   - Przeprowadzenie i wyniki egzaminów wewnętrznych teoretycznych przed wydaniem zaświadczenia o ukończeniu kursu w PKK.
2. Funkcje `OskStarostwoAuditExportService`:
   - Wybór zakresu dat (np. *Bieżący miesiąc*, *Ostatni kwartał*, *Cały rok 2026*) lub konkretnej grupy kursowej.
   - Generuje zbiorczy, urzędowo sformatowany raport kontrolny (HTML/A4 gotowy do druku oraz CSV do arkusza kalkulacyjnego) zawierający:
     1. *Karta Tytułowa Ewidencji Szkolenia Teoretycznego i Egzaminów Wewnętrznych OSK*,
     2. *Zbiorczy Rejestr Osób Szkolonych* (Lp., Imię i Nazwisko, Nr PKK, Kategoria, Liczba godzin e-learningu, Średni wynik testów modułowych, Data Egzaminu Wewnętrznego, Wynik `XX/74 pkt`, Nr Protokołu),
     3. *Komplet indywidualnych Protokołów Egzaminów Wewnętrznych (po 32 pytania każdy)* dla wszystkich wyfiltrowanych kursantów.
3. Napisz test jednostkowy i widżetowy `test/features/osk_admin/osk_starostwo_audit_export_test.dart`.
```

---

### - [ ] PROMPT 43: Interaktywny Symulator Placu Manewrowego WORD (`OskManeuveringYardSimulatorScreen`)

```text
ZADANIE:
Stwórz w `lib/features/practical/presentation/osk_maneuvering_yard_simulator_screen.dart` interaktywny moduł przygotowujący kursanta do **Części Praktycznej Egzaminu na Placu Manewrowym WORD (Zadanie 1 i Zadanie 2)** oraz zintegruj go z modułem „Pod maską i światła” i Kursem OSK.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Moduł składa się z 4 interaktywnych sekcji, które oszczędzają instruktorowi 2 godziny tłumaczenia na placu:
   - **1. Zadanie 1 na placu WORD (Checklista Losowania 1 płynu/sygnału + 1 światła):**
     - Interaktywny symulator losowania jak u egzaminatora w WORD: komputer losuje dla kursanta 1 element pod maską (np. *Poziom oleju silnikowego*) i 1 światło zewnętrzne (np. *Światło przeciwmgłowe tylne*), a kursant musi wskazać właściwy zbiornik/wskaźnik pod maską oraz sposób włączenia i sprawdzenia danego światła (z czasem 5 minut jak w WORD!).
   - **2. Przygotowanie do jazdy (Kolejność 5 kroków — najczęstszy głupi błąd na placu!):**
     - Wizualna sekwencja: `1. Fotel → 2. Zagłówek → 3. Lusterka (lewe, prawe, wewnętrzne) → 4. Zapięcie pasów bezpieczeństwa → 5. Upewnienie się, że drzwi są zamknięte` (z ostrzeżeniem: jeśli ruszysz bez zapiętych pasów lub ustawisz lusterka po ruszeniu na łuku — oblewasz!).
   - **3. Zadanie 2a: Jazda pasem ruchu do przodu i do tyłu („Rękaw / Łuk”) – Wizualny Schemat z Górnej Kamery 2D:**
     - Interaktywny schemat łuku z wymiarami, pachołkami i kopertą zatrzymania,
     - Suwak postępu auta na łuku pokazujący kursantowi dokładne wskazówki: kiedy obserwować tylną szybę i prawe/lewe lusterko, kiedy odkręcić kierownicę na prostych kołach i dlaczego nie wolno najechać na linię ani potrącić pachołka.
   - **4. Zadanie 2b: Ruszanie z miejsca do przodu na wzniesieniu („Górka”) + Tabela 12 Błędów Przerywających Egzamin:**
     - Instrukcja ruszania z hamulca postojowego (ręcznego) bez cofnięcia się pojazdu o więcej niż **0,2 metra (20 cm)** oraz kompletna tabela zachowań skutkujących natychmiastowym wynikiem negatywnym w WORD.
2. Napisz test widżetowy `test/features/practical/osk_maneuvering_yard_simulator_test.dart`.
```

---

### - [ ] PROMPT 44: Interaktywny Trener Pierwszej Pomocy Przedmedycznej i Metronom RKO 30:2 (`OskFirstAidInteractiveTrainerScreen`)

```text
ZADANIE:
Stwórz w `lib/features/osk/presentation/osk_first_aid_interactive_trainer_screen.dart` interaktywny moduł **Pierwszej Pomocy Przedmedycznej i Trenera Resuscytacji RKO (30:2)**, wykorzystywany zarówno przez kursantów w domu, jak i podczas obowiązkowych 4 godzin zajęć z ratownikiem medycznym w sali OSK.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. **Interaktywny Metronom RKO 30:2 (110 uciśnięć na minutę):**
   - Wizualny i dźwiękowy/haptyczny rytmizer prowadzący kursanta przez pełne cykle resuscytacji:
     - Odlicza w tempie **110 BPM** (standard ERC: 100–120/min) uciśnięcia klatki piersiowej `1..30` na głębokość `5–6 cm` z pulsującą animacją dłoni na mostku,
     - Po 30. uciśnięciu przełącza na fazę **„2 Oddechy Ratownicze (odchyl głowę, zatkaj nos – 2 wdechy po 1 sekundzie)”**, po czym wraca do kolejnego cyklu 30 uciśnięć!
2. **Symulator Decyzyjny Miejsca Wypadku Drogowego (5 Scenariuszy Ratowniczych):**
   - Kursant podejmuje decyzje w właściwej kolejności:
     1. *Zabezpieczenie miejsca wypadku* (światła awaryjne, kamizelka odblaskowa, trójkąt ostrzegawczy w odpowiedniej odległości, wyłączenie zapłonu w rozbitym aucie),
     2. *Wezwanie pomocy (112 / 999)* — co dokładnie podać dyspozytorowi (Gdzie? Co się stało? Ilu poszkodowanych? Jaki stan?),
     3. *Ocena przytomności i oddechu przez 10 sekund (Wzrok – Słuch – Czucie)*,
     4. *Poszkodowany nieprzytomny, ale oddychający prawidłowo -> Pozycja bezpieczna ustalona + kontrola oddechu co 1 minutę*,
     5. *Motocyklista po wypadku (kiedy wolno, a kiedy trzeba zdjąć kask) oraz tamowanie masywnego krwotoku*.
3. Napisz test widżetowy `test/features/osk/osk_first_aid_interactive_trainer_test.dart`.
```

---

### - [ ] PROMPT 45: Integracja Dziennika 30 Godzin Jazd Praktycznych z Panelem Instruktora (`OskPracticalLessonsChecklistService`)

```text
ZADANIE:
Rozbuduj moduł jazd praktycznych (`lib/features/practical/`) i zintegruj go z Panelem Instruktora OSK oraz Elektroniczną Kartą Zajęć (`OskStudentTrainingCardScreen`), dodając **Kartę Opanowania 20 Obowiązkowych Zadań Egzaminacyjnych w Ruchu Drogowym**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Zgodnie z Rozporządzeniem w sprawie egzaminowania, egzamin praktyczny w WORD obejmuje ścisłą listę zadań na placu i w ruchu drogowym. Stwórz `OskPracticalSkillsChecklist` z 20 obowiązkowymi umiejętnościami ocenianymi w skali `0..3` (*0 = Niećwiczone*, *1 = Wymaga pomocy instruktora*, *2 = Poprawnie z drobnymi błędami*, *3 = Opanowane na egzamin WORD*):
   - Plac manewrowy: (1) Płyny pod maską i światła, (2) Jazda po łuku do przodu i tyłu, (3) Ruszanie na wzniesieniu z hamulca postojowego,
   - Manewry parkowania: (4) Parkowanie prostopadłe (wjazd przodem i tyłem), (5) Parkowanie skośne, (6) Parkowanie równoległe między dwoma pojazdami, (7) Zawracanie z użyciem biegu wstecznego,
   - Skrzyżowania i ruch miejski: (8) Skrzyżowania równorzędne (prawa ręka), (9) Skrzyżowania ze znakami pierwszeństwa łamanego `T-6a`, (10) Skrzyżowania z sygnalizacją świetlną `S-1/S-2/S-3`, (11) Skrzyżowania o ruchu okrężnym (ronda, w tym z tramwajem), (12) Przejazdy tramwajowe i kolejowe, (13) Przejścia dla pieszych i przejazdy dla rowerzystów,
   - Dynamika i drogi szybkiego ruchu: (14) Zmiana pasa ruchu i zasada jazdy na suwak, (15) Wyprzedzanie i omijanie przeszkód, (16) Jazda poza obszarem zabudowanym / droga ekspresowa lub dwujezdniowa (>70 km/h), (17) Hamowanie do zatrzymania we wskazanym przez egzaminatora miejscu, (18) Hamowanie awaryjne, (19) Jazda energooszczędna (Eco-Driving i hamowanie silnikiem), (20) **Egzamin Wewnętrzny Praktyczny OSK (Plac + Miasto)**.
2. Kursant i instruktor widzą dokładny procent gotowości praktycznej (`Gotowość praktyczna do WORD: XX%`) oraz listę manewrów, które trzeba jeszcze przećwiczyć na ostatnich godzinach jazd.
3. Napisz test jednostkowy i widżetowy `test/features/practical/osk_practical_skills_checklist_test.dart`.
```

---

### - [ ] PROMPT 46: Ekran Prezentacji B2B dla Właścicieli Szkół Jazdy + Kalkulator Oszczędności OSK (`OskB2bSalesPitchDemoScreen`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/presentation/osk_b2b_sales_pitch_demo_screen.dart` interaktywny ekran sprzedażowy **„Oferta Partnerska dla Szkół Jazdy (OSK)”**, zaprojektowany tak, aby właściciel dowolnej szkoły jazdy po otwarciu linku na laptopie lub telefonie w 60 sekund zrozumiał przewagę Twojego systemu i zamówił pakiet startowy.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Sekcje ekranu `OskB2bSalesPitchDemoScreen`:
   - **1. Hero Banner B2B:** *„Zastąp przestarzałe płyty i drogie kody nowoczesną Platformą OSK z AI Instruktorem (Laptop + iPhone + Android)”*.
   - **2. Interaktywny Kalkulator Oszczędności dla Szkoły Jazdy:**
     - Suwak: *„Ilu kursantów miesięcznie szkoli Twój OSK?”* (zakres `10 .. 200 kursantów / mies.`, domyślnie `45`),
     - Przełącznik obecnego dostawcy szkoły (*Tradycyjne kody z podręcznikiem ~25 zł/os.* vs *Standardowe kody online ~18 zł/os.*),
     - Kalkulator na żywo wylicza i pokazuje wielkimi zielonymi cyframi:
       - **Koszt u konkurencji rocznie:** np. `13 500 zł / rok`,
       - **Koszt w Nauka Jazdy OSK (Pakiet Kodów 9,90 zł lub Abonament Szkoły 149 zł/mies.):** np. `1 788 zł / rok`,
       - **💰 Czysta oszczędność Twojej Szkoły Jazdy:** **`+11 712 zł zostaje w kieszeni OSK każdego roku!`**
   - **3. Tabela Porównawcza „Dlaczego Szkoły Jazdy Przechodzą do Nas”:**
     - Porównanie 1:1 ze starymi systemami na rynku: *AI Instruktor 24/7 tłumaczący skrzyżowania*, *Bramka Top 100 Pułapek podnosząca zdawalność szkoły w rankingu Starostwa*, *Oficjalne Znaki 1:1 SVG + Tablica Wykładowcy na rzutnik*, *4 języki (PL/UA/EN/DE) w cenie bez dopłat*, *Protokoły Egzaminu Wewnętrznego A4 i Raport AI dla Instruktora przed 1. jazdą*.
   - **4. Trzy Przyciski Natychmiastowego Działania (CTA):**
     1. **„▶ Uruchom Na Żywo Panel Kierownika OSK (Demo z 25 kursantami)”** -> jednym kliknięciem włącza `OskAdminPortalScreen` w trybie Live Demo,
     2. **„🎁 Wygeneruj 10 Darmowych Kodów Startowych PRO dla Swojej Szkoły”** -> otwiera kreator pakietu próbnego dla OSK,
     3. **„🖨️ Zobacz Przykładowy Protokół Egzaminu Wewnętrznego A4 i Karty QR”**.
2. Napisz test widżetowy `test/features/osk_admin/osk_b2b_sales_pitch_demo_test.dart` weryfikujący przeliczanie oszczędności na kalkulatorze i przejście do Live Demo.
```

---

### - [ ] PROMPT 47: Samoobsługowy Generator Zamówień Pakietów Kodów, Rachunków/Faktur B2B oraz Umowy RODO (`OskB2bOrderAndInvoicingService`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/services/osk_b2b_order_and_invoicing_service.dart` oraz `lib/features/osk_admin/presentation/views/osk_b2b_order_checkout_screen.dart` samoobsługowy moduł zamówień B2B dla właścicieli szkół jazdy, który od razu generuje **Umowę Licencyjną i Powierzenia Danych Osobowych (RODO)**, **Dokument Rozliczeniowy (Rachunek / Faktura Proforma w koszty OSK)** oraz aktywuje pulę kodów dla szkoły.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Formularz zamówienia / rejestracji Szkoły Jazdy (`OskB2bOrderCheckoutScreen`):
   - Dane Ośrodka: Nazwa firmy / OSK, NIP (z walidacją 10 cyfr i sumy kontrolnej polskiego numeru NIP!), Adres siedziby, Numer w rejestrze przedsiębiorców prowadzących OSK, E-mail biura, Telefon kontaktowy.
   - Wybór Planu dla Szkoły Jazdy:
     1. **Pakiet Startowy Testowy (10 kodów PRO na 90 dni — `0,00 zł` dla nowego OSK)**,
     2. **Pakiet 30 Kodów Kursanta PRO (90 dni) — `297,00 zł` (`9,90 zł / kursant`)**,
     3. **Pakiet 100 Kodów Kursanta PRO (90 dni) — `790,00 zł` (`7,90 zł / kursant`)**,
     4. **Abonament Nielimitowany OSK (do 100 aktywnych kursantów + Panel Instruktorów) — `149,00 zł / mies.`**.
   - Obowiązkowe zgody B2B:
     - Akceptacja Regulaminu Współpracy B2B dla Ośrodków Szkolenia Kierowców,
     - Akceptacja **Umowy Powierzenia Przetwarzania Danych Osobowych (RODO art. 28)** z pełnym podglądem tekstu umowy offline (Administrator: Szkoła Jazdy OSK, Podmiot Przetwarzający: Wydawca platformy, zakres: imię, nazwisko, opcjonalny nr PKK i wyniki szkolenia teoretycznego kursantów).
2. Po zatwierdzeniu:
   - Automatycznie konfiguruje `OskSchoolBrandingModel` dla tej szkoły jazdy,
   - W przypadku Pakietu Startowego (10 kodów) natychmiast generuje 10 prawdziwych kodów `OSK-...` i arkusz A4 do wydruku w biurze,
   - Generuje gotowy do wydruku / zapisu dokument **Potwierdzenie Zamówienia / Faktura Proforma / Rachunek B2B** oraz **Podpisaną Elektronicznie Umowę Powierzenia RODO (A4)** do dokumentacji księgowej szkoły jazdy!
3. Napisz test jednostkowy i widżetowy `test/features/osk_admin/osk_b2b_order_and_invoicing_test.dart` weryfikujący walidację numeru NIP, generowanie dokumentu rozliczeniowego, umowy RODO oraz natychmiastowe wydanie 10 darmowych kodów startowych.
```

---

### - [ ] PROMPT 48: Strażnik Rzetelności Egzaminu Wewnętrznego (`OskExamIntegrityGuardService`)

```text
ZADANIE:
Stwórz w `lib/features/osk/services/osk_exam_integrity_guard_service.dart` system nadzoru nad rzetelnością przeprowadzania **Oficjalnego Egzaminu Wewnętrznego Teoretycznego OSK** (`OskExamIntegrityGuardService`).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dlaczego właściciele i wykładowcy OSK tego potrzebują:
   - Gdy szkoła jazdy pozwala kursantowi przystąpić do egzaminu wewnętrznego zdalnie na laptopie w domu (lub na komputerze w sali wykładowej bez ciągłego stania instruktora za plecami), instruktor chce mieć pewność, że kursant nie przełączał okna przeglądarki, żeby szukać odpowiedzi w Google!
2. Jak działa `OskExamIntegrityGuardService` podczas trwania `OskInternalExamScreen`:
   - Monitoruje zdarzenia cyklu życia okna (`AppLifecycleState.inactive`, `paused`, `hidden`) oraz utratę fokusu okna przeglądarki / skróty kopiowania tekstu.
   - Przy pierwszym opuszczeniu okna podczas trwającego egzaminu wewnętrznego:
     - Rejestruje zdarzenie z dokładnym znacznikiem czasu i numerem pytania (`focusLostCount++`),
     - Wyświetla ostrzeżenie po powrocie: *„⚠️ Ostrzeżenie 1/3: Wykryto opuszczenie okna podczas Oficjalnego Egzaminu Wewnętrznego. Kolejne opuszczenia zostaną odnotowane na protokole dla instruktora OSK”*.
   - Jeśli `focusLostCount >= 3` (w trybie rygorystycznym `strictProctoringEnabled = true`):
     - Egzamin zostaje automatycznie przerwany z wynikiem negatywnym i adnotacją o naruszeniu samodzielności.
   - Na wygenerowanym **Protokole Egzaminu Wewnętrznego A4** (`OskExamProtocolGenerator`) pojawia się weryfikowalny wskaźnik rzetelności:
     - **`Weryfikacja samodzielności sesji: 100% (0 opuszczeń okna egzaminacyjnego)`** (lub dokładna liczba odnotowanych opuszczeń okna).
3. Napisz test jednostkowy `test/features/osk/osk_exam_integrity_guard_test.dart` symulujący zmiany `AppLifecycleState` podczas egzaminu wewnętrznego.
```

---

### - [ ] PROMPT 49: Kompletny Test Integracyjny E2E Ścieżki B2B (`test/e2e/osk_b2b_journey_test.dart`)

```text
ZADANIE:
Stwórz w `test/e2e/osk_b2b_journey_test.dart` kompleksowy test integracyjny End-to-End weryfikujący pełny cykl życia produktu B2B dla Szkół Jazdy na rozdzielczości laptopowej (`1440x900`).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
Test E2E musi w jednym spójnym scenariuszu przetestować:
1. **Strona Szkoły Jazdy (Panel Kierownika OSK):**
   - Otwarcie Panelu OSK (`/osk-admin`), skonfigurowanie brandingu szkoły (`OSK Auto-Start Wrocław`) i wygenerowanie kodu dla kursanta `OSK-AUTOSTART-...` na Kategorię B (90 dni).
2. **Strona Kursanta (Aktywacja Kodu i Co-Branding):**
   - Kursant wpisuje kod w `OskVoucherRedeemSheet` podając imię i nazwisko (`Jan Testowy`) oraz numer PKK.
   - Sprawdzenie, że `SubscriptionService` odblokował pełny status PRO (`EntitlementSource.oskSchoolVoucher`), a na ekranie głównym i w lewym `DesktopSidebar` pojawił się baner Co-Brandingu szkoły `OSK Auto-Start Wrocław`.
3. **Przejście Ścieżki „Przepustka do Auta”:**
   - Przejście przez slajdy wykładowe z oficjalnymi znakami SVG 1:1 i zaliczenie testu kontrolnego modułu (`>= 80%`).
   - Przystąpienie do **Oficjalnego Egzaminu Wewnętrznego Teoretycznego OSK** (z obsługą klawiatury fizycznej `T/N`, `A/B/C`, `Space`) i uzyskanie wyniku pozytywnego (`>= 68/74 pkt`).
4. **Weryfikacja Dokumentacji dla Starostwa i Instruktora:**
   - Sprawdzenie, że status kursanta zmienił się na **🟢 „DOPUSZCZONY DO JAZD PRAKTYCZNYCH”**,
   - Otwarcie `OskCarPassQrScreen` (Cyfrowa Przepustka do Auta) oraz `OskExamProtocolScreen` (Oficjalny Protokół A4 z tabelą 32 pytań i Raportem Diagnostycznym AI dla Instruktora).
   - Sprawdzenie, że w Panelu Kierownika OSK (`OskAdminStudentsRosterView`) kursant `Jan Testowy` widnieje jako gotowy do wejścia do auta.
```

---

### - [ ] PROMPT 50: Finalny Audyt Produkcyjny Web + Mobile B2B (`Release Readiness & Performance Benchmark`)

```text
ZADANIE:
Przeprowadź pełny audyt jakościowy, wydajnościowy i tłumaczeniowy całej platformy po wdrożeniu Paczek 1 i 2 (Prompty 01–50), gwarantując gotowość produkcyjną wersji **Web (Laptopy 16:9)**, **iOS (App Store)** oraz **Android (Google Play)**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. **Kompletność słowników lokalizacyjnych (`PL`, `EN`, `DE`, `UA`):**
   - Sprawdź, że wszystkie nowe klucze tekstowe z modułów `lib/features/signs/`, `lib/features/osk/` oraz `lib/features/osk_admin/` posiadają tłumaczenia i nie powodują braków w żadnym z 4 języków.
2. **Dostępność (`Accessibility / Semantics`) i Nawigacja Klawiaturą na Laptopach:**
   - Sprawdź poprawność fokusowania (`FocusTraversalGroup`) i skrótów klawiszowych we wszystkich ekranach desktopowych (`DesktopAppScaffold`, `DesktopWordExamStationLayout`, `OskLecturePlayerScreen`, `OskAdminPortalScreen`).
3. **Weryfikacja kompilacji i testów na 3 platformach docelowych:**
   - Uruchom `flutter analyze` (musi zwrócić `0` błędów i `0` ostrzeżeń),
   - Uruchom cały zestaw testów jednostkowych, widżetowych i E2E (`flutter test --no-pub`),
   - Zweryfikuj bezbłędną kompilację produkcyjną na przeglądarki laptopowe (`flutter build web --release`), Androida (`flutter build appbundle --release`) oraz iOS (`flutter build ios --release --no-codesign`).
```

---

## 📊 Tablica Postępu — Paczka 3 (Prompty 51–75)

### BLOK G: Interaktywne Symulatory Sytuacyjne 2D i Zaawansowany AI Instruktor 2.0 (Killer-Features)
- [ ] **PROMPT 51:** Interaktywne Laboratorium 30 Skrzyżowań WORD 2D (`OskInteractiveIntersectionLabScreen`) — kursant sam klika w pojazdy i tramwaje w kolejności przejazdu (`1 → 2 → 3 → 4`) z symulacją kolizji
- [ ] **PROMPT 52:** Symulator Punktów Karnych, Mandatów i Recydywy Drogowej 2026 (`OskPenaltyRecidivismSimulatorScreen`) — kalkulator podwójnych mandatów w recydywie i utraty prawa jazdy młodego kierowcy (limit 20 pkt)
- [ ] **PROMPT 53:** Symulator Fizyki Drogi Zatrzymania (`OskBrakingDistancePhysicsLab`) — interaktywna symulacja drogi reakcji i drogi hamowania (suchy asfalt vs deszcz vs śnieg/lód dla `30..140 km/h`)
- [ ] **PROMPT 54:** AI Egzaminator Głosowy na Placu Manewrowym (`OskVoiceExaminerSimulatorScreen`) — symulacja losowych poleceń głosowych egzaminatora WORD (TTS) pod maską i w kabinie z limitem czasu
- [ ] **PROMPT 55:** Adaptacyjny Planer Nauki AI „Zdaję za X dni” (`OskAiAdaptiveStudyPlannerService`) — automatyczny dzienny rozkład modułów i powtórek dopasowany do daty egzaminu kursanta
- [ ] **PROMPT 56:** „Klinika Błędów AI” (`OskAiMistakeClinicService` & `OskAiMistakeClinicScreen`) — automatyczne wykrywanie 3 głównych luk wiedzy kursanta i generowanie 5-minutowych mikrowykładów naprawczych
- [ ] **PROMPT 57:** Wirtualny Kokpit Samochodu Egzaminacyjnego — Symulator 32 Kontrolek Deski Rozdzielczej (`OskDashboardWarningLightsSimulatorScreen`) z podziałem Czerwone (STOP) / Żółte / Zielone / Niebieskie
- [ ] **PROMPT 58:** Atlas Samochodów Egzaminacyjnych WORD w Polsce (`OskWordExamCarsGuideScreen`) — dokładne schematy pod maską i włączników świateł dla `Toyota Yaris IV`, `Hyundai i20`, `Suzuki Swift`, `Skoda Fabia IV`, `Kia Rio`

### BLOK H: Specjalistyczne Kategorie Zawodowe (`A / C / D / T`), Kalendarz Rezerwacji Jazd i Narzędzia Retencji OSK
- [ ] **PROMPT 59:** Specjalistyczny Moduł Motocyklowy `Kat. A / A1 / A2 / AM` (`OskMotorcycleSpecialistModuleScreen`) — obsługa łańcucha, przeciwskręt, slalom wolny („ósemka”) i szybki oraz strój ochronny WORD
- [ ] **PROMPT 60:** Specjalistyczny Moduł Zawodowy `Kat. C / C+E / D` (`OskProfessionalTruckBusModuleScreen`) — symulator Tachografu Cyfrowego i Czasu Pracy Kierowcy (Rozporządzenie WE 561/2006: `4,5h -> 45 min`, `9h/10h`, `56h/90h`)
- [ ] **PROMPT 61:** Specjalistyczny Moduł `Kat. T` oraz Przyczep `B+E` (`OskTractorTrailerModuleScreen`) — ciągniki rolnicze, pojazdy wolnobieżne, hamulce najazdowe/pneumatyczne i sprzęganie zestawu
- [ ] **PROMPT 62:** System Grafikowania i Rezerwacji Jazd Praktycznych (`OskDrivingScheduleBookingService` & `OskStudentBookingScreen`) — rezerwacja terminów jazd odblokowywana automatycznie po zdaniu Egzaminu Wewnętrznego
- [ ] **PROMPT 63:** Dzienny Grafik Instruktora i Elektroniczne Potwierdzenie Odbytej Jazdy (`OskInstructorScheduleView`) — zatwierdzanie godzin, przebiegu km i tematów jazdy przez instruktora i kursanta
- [ ] **PROMPT 64:** Tablica Ogłoszeń i Komunikatów Szkoły Jazdy (`OskSchoolAnnouncementsService`) — wysyłanie powiadomień do kursantów OSK (np. termin zajęć z ratownikiem medycznym lub zmiany w biurze)
- [ ] **PROMPT 65:** Generator Opinii 5★ Google Maps i Poleceń dla Szkoły Jazdy (`OskSchoolReferralAndReviewBooster`) — automatyczne zbieranie pozytywnych opinii i poleceń dla OSK po zdanym egzaminie
- [ ] **PROMPT 66:** Interaktywny Przewodnik Formalności PKK Krok po Kroku (`OskPkkFormalitiesGuideScreen`) — od badań lekarskich i wniosku PKK w Starostwie, przez Info-Car, po odbiór mPrawa Jazdy w mObywatelu
- [ ] **PROMPT 67:** Szyfrowany Eksport / Import Pełnej Bazy Szkoły Jazdy Offline (`.oskbackup`) (`OskSchoolDatabaseBackupService`) — pełne bezpieczeństwo dokumentacji biura OSK bez internetu

### BLOK I: Wdrożenie Chmurowe, Landing Page B2B `/dla-szkol-jazdy`, Generator Ofert Handlowych A4 i Certyfikacja
- [ ] **PROMPT 68:** Reguły Bezpieczeństwa i Repozytorium Chmurowe multi-tenant dla OSK (`OskCloudMultiTenantRepository`) — ścisła izolacja danych między szkołami jazdy (`schoolId`) z pełnym trybem lokalnym
- [ ] **PROMPT 69:** Publiczny Landing Page B2B `/dla-szkol-jazdy` (`OskB2bLandingPageScreen`) — strona sprzedażowa pod wysyłkę mailową/SMS do właścicieli OSK z żywym demo i odbiorem 10 kodów
- [ ] **PROMPT 70:** Generator Spersonalizowanej Oferty Handlowej A4 z 10 Działającymi Kodami dla Konkretnej Szkoły Jazdy (`OskSalesProposalGeneratorScreen`) — gotowy wydruk do wręczenia właścicielowi OSK na spotkaniu
- [ ] **PROMPT 71:** Interaktywna Porównywarka Na Żywo „Stary Program OSK (2010) vs. Nauka Jazdy AI (2026)” (`OskCompetitorLiveComparisonModal`) na spotkania z kierownikami szkół
- [ ] **PROMPT 72:** Skrypt Budowy i Dystrybucji Wersji Web dla OSK (`tool/build_osk_web_release.sh`) + optymalizacja assetów i pamięci podręcznej przeglądarki
- [ ] **PROMPT 73:** Testy Obciążeniowe Dużego Ośrodka Szkolenia (`test/features/osk_admin/osk_large_school_stress_test.dart`) — symulacja 500 kursantów, 500 kodów i 15 000 odpowiedzi w Panelu OSK
- [ ] **PROMPT 74:** Test Integracyjny E2E Modułów Specjalistycznych, Symulatora Skrzyżowań 2D i Rezerwacji Jazd (`test/e2e/osk_practical_and_booking_e2e_test.dart`)
- [ ] **PROMPT 75:** Master Release Certification (Prompty 01–75 Complete Audit) — pełna weryfikacja `flutter analyze`, 100% testów oraz gotowości paczek Web, Android `.aab` i iOS

---

## 🛠️ SZCZEGÓŁOWE SPECYFIKACJE PROMPTÓW — PACZKA 3 (51–75)

---

### - [ ] PROMPT 51: Interaktywne Laboratorium 30 Skrzyżowań WORD 2D (`OskInteractiveIntersectionLabScreen`)

```text
ZADANIE:
Stwórz w `lib/features/osk/presentation/osk_interactive_intersection_lab_screen.dart` interaktywne laboratorium sytuacyjne 2D (**„Laboratorium 30 Skrzyżowań Egzaminacyjnych WORD”**), w którym kursant nie tylko odpowiada TAK/NIE, ale **sam klika w pojazdy na skrzyżowaniu w dokładnej kolejności, w jakiej mają prawo przejechać (`1 → 2 → 3 → 4`)**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dlaczego właściciele i wykładowcy OSK będą tym zachwyceni:
   - Na zwykłych testach kursant strzela TAK/NIE z 50% szansą trafienia. W Laboratorium Skrzyżowań musi ustalić kolejność przejazdu wszystkich 3 lub 4 uczestników ruchu (samochody osobowe, tramwaje, pojazdy uprzywilejowane, rowerzyści)!
2. Zbuduj katalog 30 interaktywnych scenariuszy skrzyżowań podzielonych na 5 poziomów trudności:
   - *Poziom 1 (Scenariusze 1–6):* Skrzyżowania równorzędne (`A-5`) z udziałem 3 i 4 pojazdów oraz tramwaju (tramwaj na równorzędnym ma zawsze pierwszeństwo niezależnie od strony!).
   - *Poziom 2 (Scenariusze 7–12):* Skrzyżowania ze znakami `D-1`, `A-7`, `B-20` (skręt w lewo przed jadącym z naprzeciwka prosto lub skręcającym w prawo).
   - *Poziom 3 (Scenariusze 13–18):* Skrzyżowania z **łamanym pierwszeństwem przejazdu (`D-1` + `T-6a` oraz `A-7` + `T-6c`)** — w tym z udziałem dwóch pojazdów na drodze głównej i dwóch na podporządkowanej!
   - *Poziom 4 (Scenariusze 19–24):* Skrzyżowania z sygnalizacją świetlną (`S-1`, warunkowa strzałka `S-2`, bezkolizyjny `S-3`) oraz sygnalizacją + znakami (gdy sygnalizacja działa, znaki pierwszeństwa `D-1`/`A-7` NIE obowiązują – ogromna pułapka WORD!).
   - *Poziom 5 (Scenariusze 25–30):* Skrzyżowania z policjantem kierującym ruchem, pojazdem uprzywilejowanym na sygnale oraz ruchem okrężnym (`C-12` + `A-7` z tramwajem wjeżdżającym vs zjeżdżającym z ronda).
3. Mechanika interakcji na makiecie `CustomPainter`:
   - Kursant klika po kolei na pojazdy `A`, `B`, `C`, `D` na skrzyżowaniu, nadając im numery kolejności `1`, `2`, `3`, `4`, a następnie klika **„▶ Sprawdź i uruchom ruch na skrzyżowaniu”**.
   - Jeśli kolejność jest poprawna: pojazdy płynnie przejeżdżają przez skrzyżowanie po swoich torach jazdy, a scenariusz zostaje oznaczony jako `Zaliczony`.
   - Jeśli kolejność jest błędna: animacja pokazuje dokładny punkt kolizji / wymuszenia pierwszeństwa na środku skrzyżowania wraz z wyjaśnieniem przepisu i przyciskiem *„✨ Dopytaj AI Instruktora”*.
4. Napisz test widżetowy `test/features/osk/osk_interactive_intersection_lab_test.dart`.
```

---

### - [ ] PROMPT 52: Symulator Punktów Karnych, Mandatów i Recydywy Drogowej 2026 (`OskPenaltyRecidivismSimulatorScreen`)

```text
ZADANIE:
Stwórz w `lib/features/compendium/presentation/osk_penalty_recidivism_simulator_screen.dart` interaktywny symulator taryfikatora mandatów, punktów karnych oraz **Recydywy Drogowej (podwójnych stawek mandatów)** wg aktualnego stanu prawnego 2026.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. **Kalkulator Przekroczenia Prędkości + Przełącznik „Warunki Recydywy (ponowne wykroczenie w ciągu 2 lat)”:**
   - Suwak przekroczenia dopuszczalnej prędkości od `+1 km/h` do `+75 km/h` oraz przełącznik *Obszar zabudowany (`D-42`)* vs *Poza obszarem zabudowanym*.
   - Natychmiastowe wyliczenie:
     - Kwoty mandatu podstawowego oraz **kwoty w recydywie (2x od progu >30 km/h: 800/1600 zł, 1000/2000 zł, 1500/3000 zł, 2000/4000 zł, 2500/5000 zł)**,
     - Liczby punktów karnych (`1..15 pkt`),
     - **Czerwonego Alertu Utraty Prawa Jazdy na 3 miesiące** przy przekroczeniu o `> 50 km/h` w obszarze zabudowanym!
2. **Symulator Konta Punktowego Młodego Kierowcy (Limit 20 pkt w 1. roku vs 24 pkt):**
   - Interaktywny koszyk wykroczeń: kursant może kliknąć np. *„Wyprzedzanie na przejściu dla pieszych (15 pkt + 1500 zł)”* + *„Rozmowa przez telefon trzymany w ręku podczas jazdy (12 pkt + 500 zł)”* i zobaczyć na żywo, że już **dwa wykroczenia tego samego dnia (27 pkt > 20 pkt)** oznaczają dla młodego kierowcy **całkowite cofnięcie uprawnień i konieczność ponownego zdawania egzaminu w WORD od zera!**
3. Dodaj wejście z ekranu Taryfikatora / Kompendium oraz z Modułu 15 Kursu OSK.
4. Napisz test widżetowy `test/features/compendium/osk_penalty_recidivism_simulator_test.dart`.
```

---

### - [ ] PROMPT 53: Symulator Fizyki Drogi Zatrzymania (`OskBrakingDistancePhysicsLab`)

```text
ZADANIE:
Stwórz w `lib/features/osk/presentation/osk_braking_distance_physics_lab_screen.dart` wizualny symulator fizyki jazdy i drogi zatrzymania pojazdu (**Droga Reakcji Kierowcy + Droga Hamowania = Całkowita Droga Zatrzymania**).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Parametry sterowane przez kursanta (lub wykładowcę na rzutniku w OSK):
   - **Prędkość początkowa pojazdu:** suwak `20 km/h .. 140 km/h` (z szybkimi przyciskami: `20 km/h Strefa zamieszkania`, `50 km/h Miasto`, `90 km/h Poza miastem`, `120 km/h Ekspresowa`, `140 km/h Autostrada`),
   - **Warunki nawierzchni (współczynnik przyczepności `μ`):**
     1. *Suchy asfalt (`μ ≈ 0.80`)*,
     2. *Mokry asfalt podczas deszczu (`μ ≈ 0.50`)*,
     3. *Ubity śnieg (`μ ≈ 0.25`)*,
     4. *Gołoledź / Lód (`μ ≈ 0.10`)*,
   - **Czas reakcji kierowcy:**
     1. *Wypoczęty kierowca (`0.9 s`)*,
     2. *Pisanie SMS / patrzenie w ekran telefonu (`2.2 s`)*,
     3. *Zmęczenie / po alkoholu (`1.8 s`)*.
2. Wizualizacja na ekranie:
   - Porównawczy wykres toru jazdy z sylwetką pieszego na przejściu w odległości `30 m`, `50 m` i `100 m`:
     - Odcinek żółty: **Droga przebyta w czasie reakcji (zanim stopa dotknie pedału hamulca!)** — $s_r = v \cdot t_r$,
     - Odcinek czerwony: **Droga efektywnego hamowania** — $s_h = \frac{v^2}{2 \cdot g \cdot \mu}$,
     - Pokazuje dokładną prędkość uderzenia w przeszkodę (w `km/h`), jeśli pieszy pojawił się np. 35 metrów przed maską!
3. Napisz test jednostkowy i widżetowy `test/features/osk/osk_braking_distance_physics_lab_test.dart` weryfikujący poprawność obliczeń fizycznych i przełączania nawierzchni.
```

---

### - [ ] PROMPT 54: AI Egzaminator Głosowy na Placu Manewrowym (`OskVoiceExaminerSimulatorScreen`)

```text
ZADANIE:
Stwórz w `lib/features/practical/presentation/osk_voice_examiner_simulator_screen.dart` interaktywny symulator rozmowy z egzaminatorem państwowym na placu manewrowym WORD (**„AI Egzaminator Głosowy – Zadanie 1 na Placu WORD”**).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Jak wygląda prawdziwy stres na placu w WORD:
   - Kursant wchodzi na plac, egzaminator włącza kamerę i mikrofon, losuje w tablecie 2 elementy (1 płyn/sygnał + 1 światło) i wydaje oficjalną komendę: *„Ma Pan/Pani 5 minut na wykonanie czynności kontrolno-obsługowych oraz przygotowanie pojazdu do jazdy”*.
2. Przebieg symulacji w `OskVoiceExaminerSimulatorScreen`:
   - System losuje oficjalny zestaw egzaminacyjny (1 z 5 elementów pod maską/sygnał dźwiękowy + 1 z 9 świateł zewnętrznych) i odczytuje polecenie egzaminatora.
   - Kursant musi w 3 krokach (w limicie 5 minut na zegarze):
     1. **Krok 1 (Pod maską):** wskazać na interaktywnym schemacie komory silnika właściwy element ORAZ wybrać prawidłową regułę kontrolną (np. przy oleju silnikowym: *poziom na bagnecie pomiędzy znacznikami MIN a MAX*; przy płynie chłodzącym: *w zbiorniczku wyrównawczym pomiędzy MIN a MAX na zimnym silniku*; przy światłach stopu: *poprosić egzaminatora o sprawdzenie z tyłu pojazdu, gdy naciskam pedał hamulca!*).
     2. **Krok 2 (Światła zewnętrzne):** włączyć właściwe światło w kabinie i wskazać miejsce jego świecenia na zewnątrz pojazdu (z uwzględnieniem pułapek: np. światła drogowe i przeciwmgłowe wymagają wcześniej włączenia świateł mijania/zapłonu, a światło cofania wymaga włączenia zapłonu i wbicia biegu wstecznego `R` bez uruchamiania silnika!).
     3. **Krok 3 (Przygotowanie w kabinie we właściwej kolejności):** `Fotel → Zagłówek → Lusterka → Pasy → Drzwi`.
   - Na końcu AI Egzaminator wystawia werdykt: **`ZADANIE 1 WYKONANE PRAWIDŁOWO – ZAPRASZAM NA PAS RUCHU (ŁUK)`** lub wskazuje dokładny błąd, przez który egzaminator w WORD poprosiłby o drugą próbę.
3. Napisz test widżetowy `test/features/practical/osk_voice_examiner_simulator_test.dart`.
```

---

### - [ ] PROMPT 55: Adaptacyjny Planer Nauki AI „Zdaję za X dni” (`OskAiAdaptiveStudyPlannerService`)

```text
ZADANIE:
Stwórz w `lib/features/osk/services/osk_ai_adaptive_study_planner_service.dart` oraz widżecie `OskDailyStudyPlanCard` inteligentny planer nauki, który automatycznie rozpisuje kursantowi dzienny plan działania od dzisiaj aż do dnia egzaminu w WORD lub egzaminu wewnętrznego w OSK.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dane wejściowe algorytmu `OskAiAdaptiveStudyPlannerService`:
   - Liczba dni pozostałych do egzaminu (`daysUntilExam`, np. `3 dni tryb ekspresowy`, `14 dni`, `30 dni`),
   - Aktualny stan zaliczenia 15 modułów e-wykładów (`completedModulesCount`),
   - Liczba nierozwiązanych błędów w `Centrum Powtórek` oraz postęp w `Top 100 Pułapek WORD`.
2. Co generuje planer na każdy dzień (`OskDailyPlanTask`):
   - Konkretną, osiągalną w 20–35 minut dzienną listę 3 zadań z bezpośrednimi przyciskami uruchomienia:
     - **Zadanie 1 (Wykład):** np. *„Przerób Moduł 05: Sygnalizacja świetlna (ok. 12 min)”*,
     - **Zadanie 2 (Trening Słabych Punktów):** np. *„Rozwiąż 20 pytań z działu: Pierwszeństwo na skrzyżowaniach”*,
     - **Zadanie 3 (Weryfikacja):** np. *„Wykonaj 1 pełną symulację egzaminu WORD na min. 68/74 pkt”*.
   - Gdy do egzaminu zostało `<= 3 dni`, planer automatycznie przełącza się w **„🚨 Tryb Ratunkowy Ostatnich 72 Godzin przed WORD”** (skupiony w 100% na *Top 100 Pułapek*, *Bliźniaczych Znakach* i *Czyszczeniu własnych błędów*).
3. Wyświetl kartę `OskDailyStudyPlanCard` na ekranie `OskCourseRoadmapScreen` oraz na `DashboardScreen`.
4. Napisz test jednostkowy `test/features/osk/osk_ai_adaptive_study_planner_test.dart` sprawdzający generowanie planu dla 30 dni, 10 dni oraz trybu ratunkowego 2 dni przed egzaminem.
```

---

### - [ ] PROMPT 56: „Klinika Błędów AI” (`OskAiMistakeClinicService` & `OskAiMistakeClinicScreen`)

```text
ZADANIE:
Stwórz w `lib/features/osk/services/osk_ai_mistake_clinic_service.dart` oraz `lib/features/osk/presentation/osk_ai_mistake_clinic_screen.dart` moduł **„Klinika Błędów AI”**, który diagnozuje powtarzające się schematy błędów kursanta i generuje dla niego spersonalizowaną sesję naprawczą.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Diagnoza przyczyn błędów (`OskAiMistakeClinicService`):
   - Zamiast pokazywać tylko surową listę 40 błędnych pytań, serwis analizuje błędy kursanta z `ProgressRepository` i grupuje je w **Karty Diagnostyczne Luk Wiedzy** (np. *„Wykryto lukę #1: Mylisz uprawnienia tramwaju na skrzyżowaniu z sygnalizacją vs bez sygnalizacji”*, *„Wykryto lukę #2: Limity prędkości pojazdu z przyczepą i w strefie zamieszkania”*).
2. Dla każdej wykrytej luki wiedzy Klinika Błędów AI generuje **3-minutową Terapię Naprawczą**:
   - **Krok 1:** Zwięzłe zestawienie zasady prawnej („Zapamiętaj raz na zawsze: różnica w 2 zdaniach”) + oficjalne tarcze znaków SVG,
   - **Krok 2:** Seria 5 pytań weryfikacyjnych dokładnie z tej luki wiedzy,
   - **Krok 3:** Odznaka *„✅ Luka wiedzy wyeliminowana (+4 pkt do prognozowanego wyniku w WORD)”*.
3. Dodaj wejście do Kliniki Błędów AI z `ReviewScreen` (Centrum Powtórek) oraz z `OskCourseRoadmapScreen`.
4. Napisz test jednostkowy i widżetowy `test/features/osk/osk_ai_mistake_clinic_test.dart`.
```

---

### - [ ] PROMPT 57: Wirtualny Kokpit Samochodu Egzaminacyjnego — Symulator 32 Kontrolek (`OskDashboardWarningLightsSimulatorScreen`)

```text
ZADANIE:
Stwórz w `lib/features/practical/presentation/osk_dashboard_warning_lights_simulator_screen.dart` interaktywny symulator deski rozdzielczej samochodu egzaminacyjnego WORD z wszystkimi **32 kontrolkami ostrzegawczymi i informacyjnymi**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Wektorowe rysowanie ikonek kontrolek (`CustomPainter` / SVG) w podziale na 3 kolory o fundamentalnym znaczeniu na egzaminie państwowym:
   - **🔴 Kontrolki CZERWONE (Zakaz dalszej jazdy – natychmiast zatrzymaj pojazd w bezpiecznym miejscu!):**
     1. *Niskie ciśnienie oleju silnikowego (czerwona oliwiarka)*,
     2. *Zbyt wysoka temperatura / brak płynu chłodzącego (czerwony termometr w cieczy)*,
     3. *Awaria układu hamulcowego / niski poziom płynu hamulcowego / zaciągnięty hamulec postojowy `(!)` / `(P)`*,
     4. *Brak ładowania akumulatora / awaria alternatora (czerwony akumulator `[- +]`)*,
     5. *Niezapięte pasy bezpieczeństwa*,
     6. *Niedomknięte drzwi lub pokrywa silnika/bagażnika*,
     7. *Awaria poduszki powietrznej Airbag / SRS*,
     8. *Awaria układu wspomagania kierownicy (czerwona kierownica z `!`)*.
   - **🟡 Kontrolki ŻÓŁTE / POMARAŃCZOWE (Informacyjno-ostrzegawcze – zachowaj ostrożność / skontroluj w serwisie):**
     9. *Światło przeciwmgłowe tylne (kreski poziome przecięte falą skierowane w prawo!)*,
     10. *System ABS*, 11. *System stabilizacji toru jazdy ESP / kontrola trakcji ASR*, 12. *Check Engine (układ sterowania silnikiem)*, 13. *Niskie ciśnienie w oponach TPMS*, 14. *Świece żarowe (silnik Diesla)*, 15. *Filtr cząstek stałych DPF*, 16. *Rezerwa paliwa*, 17. *Niski poziom płynu do spryskiwaczy*, 18. *Zużycie klocków hamulcowych*.
   - **🟢🔵 Kontrolki ZIELONE i NIEBIESKIE (Informacyjne – światła zewnętrzne):**
     19. *Światła pozycyjne (zielone)*, 20. *Światła mijania (zielone – skośne kreski w dół)*, 21. *Światła do jazdy dziennej DRL*, 22. *Światła przeciwmgłowe przednie (zielone – skośne kreski w dół przecięte falą)*, 23. *Kierunkowskazy lewy/prawy i awaryjne*, 24. *Światła drogowe „długie” (NIEBIESKA kontrolka z poziomymi kreskami – oślepia innych!)*.
2. Dwa tryby na ekranie:
   - **Tryb Eksploracji Kokpitu:** kliknięcie w dowolną kontrolkę na zegarach zapala ją i wyświetla: *Co oznacza?*, *Czy wolno kontynuować jazdę na egzaminie w WORD?*, *Jaki jest najczęstszy haczyk w pytaniach testowych?*.
   - **Tryb Szybkiego Egzaminu z Kontrolek (10 pytań):** komputer zapala kontrolkę na desce rozdzielczej i pyta: *„Podczas jazdy zapaliła się ta kontrolka. Co musisz zrobić?”*.
3. Napisz test widżetowy `test/features/practical/osk_dashboard_warning_lights_test.dart`.
```

---

### - [ ] PROMPT 58: Atlas Samochodów Egzaminacyjnych WORD w Polsce (`OskWordExamCarsGuideScreen`)

```text
ZADANIE:
Stwórz w `lib/features/practical/presentation/osk_word_exam_cars_guide_screen.dart` praktyczny przewodnik po **5 najpopularniejszych modelach samochodów egzaminacyjnych w polskich WORD-ach (`Hyundai i20`, `Toyota Yaris IV`, `Suzuki Swift`, `Skoda Fabia IV`, `Kia Rio`)**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dlaczego to hit wśród kursantów i szkół jazdy:
   - Szkoła jazdy uczy np. na Toyocie Yaris lub Hyundaiu i20, a pod maską każdego z tych aut wlew płynu do spryskiwaczy, zbiorniczek płynu chłodzącego i bagnet oleju znajdują się po zupełnie innej stronie komory silnika! Również włącznik świateł przeciwmgłowych tylnych w Toyocie/Hyundaiu jest pierścieniem na lewej manetce, a w Skodzie Fabii pokrętłem na desce rozdzielczej po lewej stronie kierownicy!
2. Dla każdego z 5 modeli aut egzaminacyjnych (`Toyota Yaris IV`, `Hyundai i20 III`, `Suzuki Swift Hybrid`, `Skoda Fabia IV`, `Kia Rio IV`) stwórz interaktywną kartę zawierającą:
   - **W których miastach / WORD-ach w Polsce najczęściej spotkasz ten model**,
   - **Interaktywny Schemat Komory Silnika 1:1 dla tego konkretnego modelu:** dokładne położenie (Lewa góra / Prawa dół / Przód silnika) 4 zbiorników + bagnetu oleju wraz z kolorem nakrętki w tym modelu (np. niebieski/czarny korek spryskiwaczy, żółty oczkowy uchwyt bagnetu oleju),
   - **Jak w tym modelu włącza się wszystkie 9 świateł zewnętrznych (Manetka przy kierownicy vs Pokrętło w Skodzie)** oraz gdzie jest dźwignia otwierania maski i jak odblokować zatrzask pod maską,
   - **Specyfika sprzęgła, skrzyni biegów (jak wrzuca się bieg wsteczny `R`: z pierścieniem do góry vs przez wciśnięcie lewarka w dół vs do końca w prawo i do tyłu!) oraz wymiary auta na łuku**.
3. Napisz test widżetowy `test/features/practical/osk_word_exam_cars_guide_test.dart`.
```

---

### - [ ] PROMPT 59: Specjalistyczny Moduł Motocyklowy `Kat. A / A1 / A2 / AM` (`OskMotorcycleSpecialistModuleScreen`)

```text
ZADANIE:
Stwórz w `lib/features/osk/presentation/specialist/osk_motorcycle_specialist_module_screen.dart` kompletny moduł specjalistyczny dla kursantów i szkół jazdy szkolących na **Kategorie Motocyklowe (`AM`, `A1`, `A2`, `A`)**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Zawartość merytoryczna i interaktywne narzędzia modułu motocyklowego:
   - **1. Uprawnienia i kategorie motocyklowe w Polsce:** dokładna tabela różnic `AM` (od 14 lat, motorower do 50 cm³ i 45 km/h), `A1` (od 16 lat, do 125 cm³, 11 kW, 0,1 kW/kg + trójkołowce do 15 kW), `A2` (od 18 lat, do 35 kW, 0,2 kW/kg, nie może powstać z motocykla o mocy ponad dwukrotnie większej!), `A` (od 20 lat przy posiadaniu A2 od 2 lat lub od 24 lat bezpośrednio).
   - **2. Czynności kontrolno-obsługowe motocykla na placu WORD (Dodatkowy obowiązkowy punkt względem Kat. B!):**
     - Sprawdzenie stanu **łańcucha napędowego** (prawidłowy luz/zwis łańcucha w połowie między zębatkami, zazwyczaj `20–30 mm`, smarowanie i czystość),
     - Sprawdzenie płynów, ogumienia, oświetlenia oraz **przemieszczenie motocykla z wyłączonym silnikiem o 5 metrów do tyłu i postawienie na podpórce**.
   - **3. Schematy zadań na placu manewrowym WORD dla motocykli:**
     - *Slalom wolny („Ósemka” w prostokącie + bramki)*,
     - *Slalom szybki (średnia prędkość min. 30 km/h, na 2. lub 3. biegu!)*,
     - *Ominięcie przeszkody przy prędkości min. 50 km/h*,
     - *Ruszanie na wzniesieniu i hamowanie awaryjne*.
   - **4. Fizyka jazdy motocyklem z pytań specjalistycznych WORD:** technika **przeciwskrętu** (pchnięcie prawej manetki pochyla motocykl w prawo!), rozkład siły hamowania (70–80% hamulec przedni + 20–30% tylny), jazda w deszczu po białych pasach i szynach tramwajowych.
2. Przycisk **„🎯 Rozpocznij Trening Pytań Specjalistycznych Kat. A z bazy Ministerstwa”**.
3. Napisz test widżetowy `test/features/osk/osk_motorcycle_specialist_module_test.dart`.
```

---

### - [ ] PROMPT 60: Specjalistyczny Moduł Zawodowy `Kat. C / C+E / D` i Symulator Tachografu (`OskProfessionalTruckBusModuleScreen`)

```text
ZADANIE:
Stwórz w `lib/features/osk/presentation/specialist/osk_professional_truck_bus_module_screen.dart` specjalistyczny moduł dla kursantów i ośrodków szkolących kierowców zawodowych (**Samochody Ciężarowe `Kat. C / C+E` oraz Autobusy `Kat. D`**) z interaktywnym **Symulatorem Czasu Pracy Kierowcy i Tachografu (Rozporządzenie WE 561/2006)**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. **Interaktywny Symulator i Kalkulator Czasu Pracy Kierowcy (90% pytań specjalistycznych Kat. C i D!):**
   - Wizualna oś czasu doby i tygodnia kierowcy zawodowego z dokładnymi normami:
     - **Jazda ciągła:** maksymalnie **`4 godziny i 30 minut (4,5 h)`** → po niej obowiązkowa przerwa min. **`45 minut`** (lub podzielona wyłącznie w kolejności: **najpierw min. `15 minut`, potem min. `30 minut`** — nigdy odwrotnie `30+15`!),
     - **Jazda dzienna:** standardowo **`9 godzin`** (możliwość wydłużenia do **`10 godzin`** maksymalnie **2 razy w tygodniu**),
     - **Jazda tygodniowa i dwutygodniowa:** maksymalnie **`56 godzin` w jednym tygodniu** oraz maksymalnie **`90 godzin` w dwóch kolejnych tygodniach** (np. jeśli w 1. tygodniu jechał 56h, to w 2. tygodniu może jechać maksymalnie `90 - 56 = 34 godziny`!),
     - **Odpoczynek dzienny:** regularny min. **`11 godzin`** (lub dzielony **`3h + 9h = 12h`**), skrócony min. **`9 godzin`** (maksymalnie 3 razy między dwoma tygodniowymi okresami odpoczynku),
     - **Odpoczynek tygodniowy:** regularny min. **`45 godzin`**, skrócony min. **`24 godziny`**.
2. **Wymiary, Masy, Obciążenia Osi i Sprzęganie Przyczepy (`C+E` / `D`):**
   - Maksymalna długość pojedynczego pojazdu (`12 m`), autobusu 2-osiowego (`13,5 m`), autobusu `>=3`-osiowego (`15 m`), autobusu przegubowego (`18,75 m`), ciągnika z naczepą (`16,50 m`), samochodu ciężarowego z przyczepą (`18,75 m`), maksymalna szerokość (`2,55 m` / chłodnia `2,60 m`), maksymalna wysokość (`4,00 m`).
   - Kolejność czynności przy sprzęganiu i rozprzęganiu przyczepy na placu WORD (zabezpieczenie kół klinami!).
3. Przycisk szybkiego treningu pytań specjalistycznych `Kat. C` lub `Kat. D`.
4. Napisz test jednostkowy i widżetowy `test/features/osk/osk_professional_truck_bus_module_test.dart`.
```

---

### - [ ] PROMPT 61: Specjalistyczny Moduł `Kat. T` oraz Przyczep `B+E` (`OskTractorTrailerModuleScreen`)

```text
ZADANIE:
Stwórz w `lib/features/osk/presentation/specialist/osk_tractor_trailer_module_screen.dart` moduł specjalistyczny dla kursantów zdających na **Kategorię T (Ciągnik rolniczy i pojazd wolnobieżny z przyczepami)** oraz jazdę z przyczepą (`Kat. B / B+E`).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Kompletne zestawienie przepisów egzaminacyjnych WORD dla `Kat. T`:
   - **Uprawnienia i wiek:** od 16 lat, ciągnik rolniczy z przyczepą (przyczepami) lub pojazd wolnobieżny z przyczepą (przyczepami) + pojazdy z kategorii AM.
   - **Limity prędkości i zakazy:** maksymalna prędkość ciągnika rolniczego (także z przyczepą) w Polsce = **`30 km/h`**, pojazdu wolnobieżnego = **`25 km/h`** (zakaz wjazdu na autostrady `D-9` i drogi ekspresowe `D-7`).
   - **Oznakowanie i wyposażenie obowiązkowe:** tablica wyróżniająca pojazdy wolnobieżne i ciągniki (trójkąt ze ściętymi wierzchołkami na tyle pojazdu/przyczepy), lusterka zewnętrzne, gaśnica, trójkąt ostrzegawczy, układ hamulcowy pneumatyczny (jedno- i dwuprzewodowy) oraz mechanizm blokady mechanizmu różnicowego i rozłączanych pedałów hamulca (podczas jazdy po drodze publicznej pedały hamulca lewego i prawego koła MUSZĄ być spięte razem!).
   - **Dopuszczalna długość zestawu ciągnika z dwiema przyczepami (`22 m`)**, zakaz przewozu osób na przyczepie (z wyjątkiem drużyny roboczej pod określonymi warunkami).
2. Przycisk treningu pytań specjalistycznych `Kat. T` z oficjalnej bazy Ministerstwa.
3. Napisz test widżetowy `test/features/osk/osk_tractor_trailer_module_test.dart`.
```

---

### - [ ] PROMPT 62: System Grafikowania i Rezerwacji Jazd Praktycznych (`OskDrivingScheduleBookingService` & `OskStudentBookingScreen`)

```text
ZADANIE:
Stwórz w `lib/features/osk/services/osk_driving_schedule_booking_service.dart` oraz `lib/features/osk/presentation/osk_student_booking_screen.dart` wbudowany system **Rezerwacji Jazd Praktycznych w Samochodzie Szkoleniowym OSK**, ściśle połączony z bramką zaliczenia teorii („Przepustką do Auta”).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. **Automatyczna Bramka Dopuszczenia do Rezerwacji Jazd (To, o czym marzy każdy właściciel OSK):**
   - Jeśli kursant **NIE zaliczył jeszcze ścieżki teoretycznej i Oficjalnego Egzaminu Wewnętrznego** (i instruktor nie nadał mu ręcznego wyjątku), kalendarz jazd pokazuje dostępne terminy instruktorów w trybie podglądu z wyraźną blokadą:
     - *„🔒 Rezerwacja jazd w samochodzie zostanie odblokowana automatycznie natychmiast po zdaniu Egzaminu Wewnętrznego Teoretycznego (68/74 pkt). Brakuje Ci: X modułów / Egzaminu Wewnętrznego”*.
   - Gdy kursant **ma status 🟢 „DOPUSZCZONY DO JAZD PRAKTYCZNYCH”**, może jednym kliknięciem rezerwować wolne 2-godzinne bloki jazd wystawione przez swojego instruktora!
2. Funkcje `OskStudentBookingScreen`:
   - Wybór instruktora i pojazdu szkoleniowego szkoły (np. *„Piotr Nowak – Hyundai i20 (DW 4829X)”*, *„Anna Kowalska – Toyota Yaris IV (DW 9102Y)”*),
   - Kalendarz tygodniowy z wolnymi okienkami godzinowymi (`08:00–10:00`, `10:00–12:00`, `14:00–16:00`, `16:00–18:00`, `18:00–20:00`),
   - Wybór celu jazdy (np. *„Plac manewrowy + pierwsze jazdy w mieście”*, *„Skrzyżowania i ronda w centrum”*, *„Trasa egzaminacyjna WORD”*, *„Egzamin Wewnętrzny Praktyczny”*),
   - Licznik wykorzystanych i zaplanowanych godzin z puli 30 godzin kursu (`Zrealizowano: X h • Zaplanowano: Y h • Pozostało do umówienia: Z h z 30 h`) oraz możliwość odwołania jazdy z wyprzedzeniem min. 24h.
3. Napisz test jednostkowy i widżetowy `test/features/osk/osk_driving_schedule_booking_test.dart` weryfikujący blokadę rezerwacji przed egzaminem wewnętrznym oraz pełny proces rezerwacji po jego zdaniu.
```

---

### - [ ] PROMPT 63: Dzienny Grafik Instruktora i Elektroniczne Potwierdzenie Odbytej Jazdy (`OskInstructorScheduleView`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/presentation/views/osk_instructor_schedule_view.dart` widok **Grafiku Jazd Instruktora** w Panelu Administracyjnym OSK (`/osk-admin`), zintegrowany z rezerwacjami kursantów i dziennikiem 30 godzin praktycznych.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Funkcje `OskInstructorScheduleView` dla instruktora i kierownika OSK:
   - **Kalendarz Dzienny i Tygodniowy Instruktorów Szkoły:**
     - Dodawanie wolnych bloków godzinowych jednym kliknięciem (*„+ Wystaw wolne terminy jazd na ten tydzień”*),
     - Podgląd zarezerwowanych jazd z imieniem i nazwiskiem kursanta, jego numerem telefonu, wybranym pojazdem i informacją diagnostyczną AI (*„Uwaga na tej jeździe: kursant miał błędy na rondach i strzałce S-2”*).
   - **Zatwierdzanie Odbytej Jazdy Praktycznej („Zamknij i Podpisz Jazdę w Karcie Zajęć”):**
     - Po zakończeniu 2-godzinnej jazdy instruktor klika **„✅ Potwierdź odbycie jazdy (2h)”**, wpisuje przejechane kilometry (np. `42 km`), wystawia ocenę postępu (`1..5 ★`), zaznacza przećwiczone manewry z listy 20 zadań WORD i dopisuje krótką notatkę dla kursanta na kolejną jazdę.
     - Zatwierdzona jazda automatycznie dopisuje się do **Elektronicznej Karty Przeprowadzonych Zajęć** kursanta (`OskStudentTrainingCardScreen`) oraz zwiększa jego licznik wyjeżdżonych godzin (`X / 30 h`).
2. Dodaj zakładkę `Grafik Jazd & Instruktorzy` w `OskAdminPortalScreen`.
3. Napisz test widżetowy `test/features/osk_admin/osk_instructor_schedule_view_test.dart`.
```

---

### - [ ] PROMPT 64: Tablica Ogłoszeń i Komunikatów Szkoły Jazdy (`OskSchoolAnnouncementsService`)

```text
ZADANIE:
Stwórz w `lib/features/osk/services/osk_school_announcements_service.dart` oraz widżecie `OskSchoolAnnouncementBanner` system komunikacji bezpośredniej **Biuro OSK ➔ Kursanci Szkoły Jazdy**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. W Panelu Administracyjnym OSK (`OskAdminPortalScreen`):
   - Kierownik szkoły jazdy lub wykładowca może opublikować ogłoszenie dla wszystkich swoich kursantów (lub konkretnej grupy kursowej) z wyborem typu:
     - 🚑 *Termin obowiązkowych zajęć z Pierwszej Pomocy z ratownikiem medycznym*,
     - 📅 *Harmonogram wykładów / dyżur egzaminów wewnętrznych w biurze*,
     - 🚗 *Wolne terminy jazd dodatkowych przed egzaminem w WORD*,
     - 📢 *Ważny komunikat organizacyjny biura OSK*.
   - Zawiera tytuł, treść, datę wydarzenia oraz opcjonalny link / przycisk kontaktu.
2. W aplikacji kursanta (na telefonie i laptopie):
   - Nieprzeczytane ogłoszenie ze szkoły jazdy wyświetla się w widocznym banerze `OskSchoolAnnouncementBanner` pod nagłówkiem Co-Brandingu szkoły na `DashboardScreen` oraz w `OskCourseRoadmapScreen` z przyciskiem *„Potwierdzam zapoznanie się”*.
   - W Panelu Kierownika OSK widać licznik, ilu kursantów potwierdziło odczytanie komunikatu!
3. Napisz test jednostkowy i widżetowy `test/features/osk/osk_school_announcements_test.dart`.
```

---

### - [ ] PROMPT 65: Generator Opinii 5★ Google Maps i Poleceń dla Szkoły Jazdy (`OskSchoolReferralAndReviewBooster`)

```text
ZADANIE:
Stwórz w `lib/features/osk/services/osk_school_referral_service.dart` oraz `lib/features/osk/widgets/osk_school_review_booster_card.dart` moduł marketingowy dla szkół jazdy, który pomaga właścicielowi OSK zbierać **5-gwiazdkowe opinie w Google Maps** oraz pozyskiwać nowych kursantów z polecenia.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dlaczego ten moduł sprawia, że właściciel OSK podpisuje z Tobą umowę od ręki:
   - Dla każdej lokalnej szkoły jazdy najważniejszym źródłem nowych klientów za 4500 zł jest **wizytówka Google Maps (Google Moja Firma)** oraz polecenia znajomych ze szkoły średniej / studiów.
2. Jak działa `OskSchoolReviewBoosterCard`:
   - W `OskSchoolBrandingModel` właściciel szkoły jazdy może podać link do wizytówki Google Maps swojego OSK oraz tekst bonusu za polecenie znajomego (np. *„Poleć nasz OSK znajomemu – otrzymasz 1 godzinę jazdy doszkalającej przed WORD gratis!”*).
   - W momencie maksymalnej satysfakcji kursanta (zaraz po zdaniu **Oficjalnego Egzaminu Wewnętrznego** z wynikiem `>= 68/74 pkt` lub po ukończeniu 15 modułów):
     - Wyświetla kartę gratulacyjną z nazwą szkoły jazdy oraz dwoma przyciskami:
       1. **„⭐ Oceń swoją szkołę jazdy [Nazwa OSK] na 5 gwiazdek”**,
       2. **„📲 Wyślij znajomemu zaproszenie na kurs w [Nazwa OSK]”** (generuje estetyczną wiadomość polecającą z kodem polecającym kursanta).
3. W Panelu Administracyjnym OSK kierownik widzi statystyki: liczba kliknięć w wizytówkę opinii oraz wygenerowanych poleceń szkoły przez kursantów.
4. Napisz test widżetowy `test/features/osk/osk_school_referral_booster_test.dart`.
```

---

### - [ ] PROMPT 66: Interaktywny Przewodnik Formalności PKK Krok po Kroku (`OskPkkFormalitiesGuideScreen`)

```text
ZADANIE:
Stwórz w `lib/features/osk/presentation/osk_pkk_formalities_guide_screen.dart` interaktywną checklistę formalności dla kandydata na kierowcę: **„Od Zera do Odbioru Prawa Jazdy w mObywatelu – Przewodnik PKK 2026”**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dlaczego biura OSK tego potrzebują:
   - Biuro każdej szkoły jazdy codziennie odbiera 20 telefonów z tymi samymi pytaniami: *„Skąd wziąć numer PKK?”, „Ile kosztuje lekarz?”, „Kiedy mój profil PKK odblokuje się w Info-Car?”, „Kiedy pojawi się tymczasowe prawo jazdy w mObywatelu?”*.
2. Stwórz interaktywną, odhaczaną przez kursanta (`SharedPreferences`) oś 7 kroków formalnych z aktualnymi kwotami i podstawami prawnymi 2026:
   - **Krok 1: Orzeczenie lekarskie o braku przeciwwskazań do kierowania pojazdem** (ustawowa cena: `200 zł`, jakie badania obejmuje: wzrok, słuch, równowaga, poziom cukru).
   - **Krok 2: Zdjęcie biometryczne `35 x 45 mm`** (+ zgoda rodziców/opiekunów, jeśli kursant zaczyna kurs na 3 miesiące przed 18. urodzinami!).
   - **Krok 3: Wyrobienie numeru PKK (Profil Kandydata na Kierowcę) w Wydziale Komunikacji Starostwa / Urzędu Miasta lub przez ePUAP** (koszt: `0 zł`, wydawany od ręki lub do 2 dni roboczych, 20-cyfrowy numer).
   - **Krok 4: Zapis do OSK, przekazanie numeru PKK i ukończenie 30h teorii + 4h pierwszej pomocy + Egzamin Wewnętrzny Teoretyczny** (połączony bezpośrednio ze statusem `OskCourseRoadmapScreen`!).
   - **Krok 5: Ukończenie 30h jazd praktycznych + Egzamin Wewnętrzny Praktyczny i aktualizacja PKK przez kierownika OSK** (dopiero po zamknięciu PKK przez szkołę można zapisać się na egzamin w WORD!).
   - **Krok 6: Zapis na egzamin państwowy w WORD (stacjonarnie lub w systemie Info-Car)** (aktualne stawki egzaminacyjne i co zabrać na egzamin: ważny dowód osobisty / paszport / mDowód w aplikacji mObywatel!).
   - **Krok 7: Tymczasowe Elektroniczne Prawo Jazdy w aplikacji mObywatel (natychmiast po zatwierdzeniu wyniku pozytywnego przez egzaminatora WORD!) + opłata `100,50 zł` za wydanie plastikowego dokumentu w Starostwie**.
3. Napisz test widżetowy `test/features/osk/osk_pkk_formalities_guide_test.dart`.
```

---

### - [ ] PROMPT 67: Szyfrowany Eksport / Import Pełnej Bazy Szkoły Jazdy Offline (`.oskbackup`) (`OskSchoolDatabaseBackupService`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/services/osk_school_database_backup_service.dart` narzędzie do tworzenia i odtwarzania **Kompletnej Kopii Zapasowej Bazy Szkoły Jazdy (`OSK Backup JSON`)** w Panelu Administracyjnym OSK.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Zakres kopii zapasowej szkoły jazdy:
   - Dane identyfikacyjne i branding szkoły (`OskSchoolBrandingModel`),
   - Kompletna lista kursantów szkoły wraz z ich postępami w 15 modułach, czasem nauki i wynikami,
   - Wszystkie wygenerowane kody dostępowe (`OskVoucher`),
   - Wszystkie grupy kursowe, harmonogramy, ogłoszenia szkoły i grafik jazd,
   - Kompletne archiwum protokołów egzaminów wewnętrznych dla Starostwa,
   - Suma kontrolna integralności SHA-256 całego archiwum.
2. Funkcje w zakładce Ustawienia Panelu OSK:
   - **„💾 Pobierz Pełną Kopię Zapasową Bazy Szkoły (Plik JSON / Schowek)”** — działa zarówno w przeglądarce (`Flutter Web`), jak i na urządzeniach mobilnych/desktopowych,
   - **„📂 Przywróć / Scal Bazę Szkoły z Kopii Zapasowej”** — weryfikuje sumę kontrolną SHA-256 i bezstratnie przywraca lub scala bazę danych (np. przy przenoszeniu bazy z jednego laptopa w biurze OSK na drugi!).
3. Napisz test jednostkowy `test/features/osk_admin/osk_school_database_backup_test.dart` weryfikujący pełny eksport, weryfikację sumy kontrolnej SHA-256, wyczyszczenie bazy i 100% odtworzenie wszystkich kursantów, kodów i protokołów.
```

---

### - [ ] PROMPT 68: Reguły Bezpieczeństwa i Repozytorium Chmurowe Multi-Tenant dla OSK (`OskCloudMultiTenantRepository`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/repositories/osk_cloud_multi_tenant_repository.dart` wielodostępne (Multi-Tenant) repozytorium danych szkół jazdy z rygorystyczną izolacją danych między ośrodkami (`schoolId`).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Architektura Multi-Tenant (wiele szkół jazdy w jednym systemie):
   - Każda szkoła jazdy posiada unikalny identyfikator `schoolId` (np. `osk_autostart_wroclaw`, `osk_elita_warszawa`) oraz klucz dostępowy kierownika ośrodka.
   - Repozytorium gwarantuje, że zapytania o kursantów, kody voucherów, protokoły egzaminów wewnętrznych i grafik jazd są zawsze filtrowane i izolowane po `schoolId` (Szkoła A nigdy nie ma dostępu do kursantów ani kodów Szkoły B!).
2. Obsługa przełączania i wielu oddziałów szkoły jazdy:
   - Jeśli właściciel posiada 2 oddziały szkoły jazdy w różnych miastach, może przełączać aktywny oddział w Panelu OSK.
3. Pełna symetria działania `Cloud + Local`:
   - Repozytorium zapisuje każdą operację natychmiast w pamięci lokalnej (`SharedPreferences` / IndexedDB w przeglądarce) i synchronizuje z adapterem chmurowym (`OskCloudBackendAdapter` z Promptu 26), zapewniając 0 ms opóźnień w interfejsie na laptopie.
4. Napisz test jednostkowy `test/features/osk_admin/osk_cloud_multi_tenant_isolation_test.dart` weryfikujący, że utworzenie kursantów i kodów w `Szkoła A` oraz `Szkoła B` zachowuje 100% izolację danych między oboma ośrodkami.
```

---

### - [ ] PROMPT 69: Publiczny Landing Page B2B `/dla-szkol-jazdy` (`OskB2bLandingPageScreen`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/presentation/osk_b2b_landing_page_screen.dart` dedykowany, wysokokonwertujący **Landing Page B2B pod bezpośrednim adresem URL `/dla-szkol-jazdy`** w `app_router.dart` (dostępny bez logowania po otwarciu linku w przeglądarce na laptopie właściciela szkoły jazdy).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dlaczego osobny URL `/dla-szkol-jazdy` jest kluczowy dla Twojej sprzedaży:
   - Gdy dzwonisz lub wysyłasz maila/SMS do właściciela szkoły jazdy, wysyłasz mu jeden bezpośredni link: `twojadomena.pl/#/dla-szkol-jazdy`. Właściciel klika i zamiast ekranu dla kursanta widzi profesjonalną stronę B2B stworzoną specjalnie dla Kierowników OSK!
2. Struktura Landing Page `/dla-szkol-jazdy` (Desktop 16:9 & Mobile Responsive):
   - **Górny Pasek Nawigacji B2B:** Logo + napis *„Platforma Szkoleniowa dla Ośrodków Szkolenia Kierowców (OSK)”*, przyciski szybkiego przewinięcia: *Funkcje dla OSK*, *Kalkulator Oszczędności*, *Protokoły dla Starostwa*, *Cennik Hurtowy Kodów*, oraz wyróżniony przycisk **`Zaloguj do Panelu OSK`** i **`Otwórz Żywe Demo`**.
   - **Sekcja 1 (Hero + Interaktywny Podgląd 3 Ekranów):** pokazuje jak 1 kod kursanta działa jednocześnie na **Laptopie 16:9**, **iPhonie** i **Androidzie** z logotypem szkoły jazdy, 30h e-wykładów, Oficjalnymi Znakami 1:1 SVG i AI Instruktorem.
   - **Sekcja 2 (Rozwiązanie 4 Największych Problemów Właściciela OSK):**
     1. *Koniec z tłumaczeniem teorii w aucie podczas pierwszych godzin jazd (AI Instruktor + Bramka Przepustki do Auta)*,
     2. *Wyższe miejsce szkoły w oficjalnym rankingu zdawalności Starostwa (Moduł Top 100 Pułapek WORD)*,
     3. *Gotowe Protokoły Egzaminu Wewnętrznego A4 i Teczka Kontrolna dla Starostwa w 1 kliknięcie*,
     4. *O 50–70% niższy koszt kodów dla kursantów niż w tradycyjnych hurtowniach OSK*.
   - **Sekcja 3:** Wbudowany interaktywny **Kalkulator Oszczędności Rocznych Szkoły Jazdy** oraz formularz **„Pobierz 10 Darmowych Kodów Startowych PRO dla Swojego OSK w 30 sekund (bez zobowiązań)”**.
3. Napisz test widżetowy `test/features/osk_admin/osk_b2b_landing_page_test.dart` sprawdzający nawigację bezpośrednio na `/dla-szkol-jazdy` i działanie formularza odbioru 10 darmowych kodów.
```

---

### - [ ] PROMPT 70: Generator Spersonalizowanej Oferty Handlowej A4 z 10 Działającymi Kodami dla Konkretnej Szkoły Jazdy (`OskSalesProposalGeneratorScreen`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/presentation/views/osk_sales_proposal_generator_screen.dart` Twoje tajne narzędzie sprzedażowe: **Generator Spersonalizowanych Pakietów Wdrożeniowych A4 dla Dowolnej Szkoły Jazdy w Polsce**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Jak będziesz tego używać do zdobywania szkół jazdy:
   - Przed wizytą w lokalnej szkole jazdy (albo przed wysłaniem do niej maila) otwierasz `OskSalesProposalGeneratorScreen` i wpisujesz tylko 3 rzeczy:
     1. **Nazwę docelowej szkoły jazdy** (np. *„OSK Auto-Szkoła Marek Wiśniewski”*),
     2. **Miasto** (np. *„Wrocław”*),
     3. **Szacowaną liczbę kursantów miesięcznie** (np. `40 kursantów`).
2. Co system generuje automatycznie w 2 sekundy:
   - Tworzy profil tej szkoły jazdy i generuje dla niej **10 PRAWDZIWYCH, DZIAŁAJĄCYCH KODÓW TESTOWYCH PRO** (np. `OSK-AUTOSZKOLA-B90-...`),
   - Generuje gotowy do wydruku (lub wysyłki PDF/HTML) **2-stronicowy Spersonalizowany Pakiet Wdrożeniowy A4**:
     - **Strona 1 (List Przewodni i Wyliczenie Oszczędności dla tej konkretnej szkoły):**
       *„Dedykowana propozycja wdrożenia Platformy E-Learningowej i Egzaminu Wewnętrznego z AI Instruktorem dla: OSK Auto-Szkoła Marek Wiśniewski (Wrocław)”* wraz z wyliczeniem rocznych oszczędności przy 40 kursantach/mies., podglądem jak aplikacja wygląda z ich nazwą w nagłówku (Co-Branding) oraz porównaniem funkcji.
     - **Strona 2 (Arkusz 10 Darmowych Kart Startowych z Kodami QR dla Pierwszych 10 Kursantów tej szkoły):**
       8+2 gotowych do wycięcia kart z kodami QR i nazwą *„OSK Auto-Szkoła Marek Wiśniewski”*, które właściciel szkoły może tego samego dnia rozdać swoim kursantom na sali wykładowej i przekonać się, jak bardzo są zachwyceni!
3. Napisz test jednostkowy i widżetowy `test/features/osk_admin/osk_sales_proposal_generator_test.dart`.
```

---

### - [ ] PROMPT 71: Interaktywna Porównywarka Na Żywo „Stary Program OSK vs. Nauka Jazdy AI 2026” (`OskCompetitorLiveComparisonModal`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/presentation/widgets/osk_competitor_live_comparison_modal.dart` interaktywną porównywarkę na spotkania sprzedażowe z właścicielami i wykładowcami szkół jazdy.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Widok porównuje w 5 kluczowych scenariuszach pracy szkoły jazdy **„Tradycyjny Program / Płyty / Stare Kody Online”** vs **„Nauka Jazdy OSK 2026 (Web + iOS + Android + AI)”**:
   - *Scenariusz 1: Kursant nie rozumie pytania ze skrzyżowaniem o 22:00 w domu* (Stary system: zakuwa odpowiedź na pamięć lub męczy instruktora na jeździe vs Nasz system: klika `✨ Zapytaj AI Instruktora` + otwiera `Symulator Skrzyżowań 2D` + widzi `Oficjalne Znaki 1:1 SVG`).
   - *Scenariusz 2: Wydanie dostępu nowemu kursantowi w biurze OSK* (Stary system: zamawianie paczek zdrapek kurierem za 20–29 zł/szt. vs Nasz system: wygenerowanie i wydruk kart z kodem QR i logiem szkoły w 5 sekund za ułamek ceny).
   - *Scenariusz 3: Dopuszczenie kursanta do pierwszej jazdy w aucie* (Stary system: instruktor nie wie, czy kursant cokolwiek umie vs Nasz system: cyfrowa `Przepustka do Auta` + `Raport Diagnostyczny AI dla Instruktora przed 1. jazdą`).
   - *Scenariusz 4: Kontrola ze Starostwa / Wydziału Komunikacji* (Stary system: szukanie papierowych kartek z egzaminów wewnętrznych vs Nasz system: 1 kliknięcie `Eksportuj Teczkę Kontrolną A4 dla Starostwa`).
   - *Scenariusz 5: Kursant obcojęzyczny (Ukraina / English / Deutsch)* (Stary system: dopłata za osobne podręczniki i brak tłumaczenia komend egzaminatora vs Nasz system: 4 języki w standardzie + słownik polskich tabliczek i komend WORD).
2. Przy każdym scenariuszu znajduje się przycisk **„▶ Pokaż tę funkcję na żywo”**, który natychmiast otwiera odpowiedni moduł aplikacji podczas rozmowy z właścicielem szkoły!
3. Napisz test widżetowy `test/features/osk_admin/osk_competitor_live_comparison_test.dart`.
```

---

### - [ ] PROMPT 72: Skrypt Budowy i Dystrybucji Wersji Web dla OSK (`tool/build_osk_web_release.sh`)

```text
ZADANIE:
Stwórz w `tool/build_osk_web_release.sh` zautomatyzowany skrypt budujący i weryfikujący produkcyjną wersję przeglądarkową na laptopy (`Flutter Web Release`) wraz z dokumentacją wdrożeniową `OSK_WEB_DEPLOYMENT.md`.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Skrypt `tool/build_osk_web_release.sh` (`chmod +x`):
   - Weryfikuje czystość `flutter analyze`,
   - Sprawdza kompletność bazy znaków `assets/road_signs_pl.json` oraz wektorów `assets/signs_svg/`,
   - Buduje zoptymalizowaną paczkę produkcyjną `flutter build web --release`,
   - Weryfikuje obecność wygenerowanych plików w `build/web/` (`index.html`, `manifest.json`, `flutter_bootstrap.js`, `main.dart.js`, `assets/road_signs_pl.json`, `assets/signs_svg/`) i wypisuje dokładny rozmiar bundla oraz gotowe komendy publikacji na **Firebase Hosting / Cloudflare Pages / Netlify**.
2. Dokument `OSK_WEB_DEPLOYMENT.md`:
   - Zawiera instrukcję krok po kroku (3 komendy), jak opublikować wersję przeglądarkową na darmowym hostingu (`Firebase Hosting` lub `Cloudflare Pages`) pod własną domeną oraz jakie bezpośrednie linki wysyłać:
     - Kursantom do nauki na laptopie (`https://twojadomena.pl/`),
     - Na laptopy w sali wykładowej OSK w trybie Kiosku Egzaminacyjnego (`https://twojadomena.pl/#/osk/kiosk`),
     - Właścicielom szkół jazdy z ofertą współpracy (`https://twojadomena.pl/#/dla-szkol-jazdy`),
     - Kierownikom i instruktorom OSK do Panelu Administracyjnego (`https://twojadomena.pl/#/osk-admin`).
3. Napisz test `test/core/osk_web_deployment_script_test.dart` weryfikujący obecność i poprawność skryptu oraz konfiguracji routingu webowego.
```

---

### - [ ] PROMPT 73: Testy Obciążeniowe Dużego Ośrodka Szkolenia (`test/features/osk_admin/osk_large_school_stress_test.dart`)

```text
ZADANIE:
Stwórz w `test/features/osk_admin/osk_large_school_stress_test.dart` zestaw testów wydajnościowych i obciążeniowych symulujących pracę dużego Ośrodka Szkolenia Kierowców (SuperOSK / sieć szkół jazdy).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Test musi wygenerować w pamięci i zapisać w repozytorium:
   - **500 kursantów** przypisanych do 10 grup kursowych w 4 językach (`PL`, `UA`, `EN`, `DE`),
   - **500 kodów dostępowych (`OskVoucher`)** w różnych stanach (`Wolny`, `Aktywny`, `Wygasł`),
   - **500 protokołów egzaminów wewnętrznych** (po 32 pytania każdy = **16 000 zapisanych odpowiedzi egzaminacyjnych!**).
2. Zweryfikuj w teście (z pomiarem czasu wykonania `Stopwatch`):
   - Czas filtrowania, wyszukiwania po nazwisku/PKK i sortowania tabeli 500 kursantów wynosi `< 50 ms`,
   - Obliczenie analityki zdawalności szkoły i mapy cieplnej 22 działów dla 500 kursantów trwa `< 100 ms`,
   - Wygenerowanie zbiorczej Teczki Kontrolnej dla Starostwa (`OskStarostwoAuditExportService`) oraz Pełnej Kopii Zapasowej Bazy Szkoły (`OskSchoolDatabaseBackupService`) z weryfikacją SHA-256 przebiega bezbłędnie i bez wycieków pamięci.
```

---

### - [ ] PROMPT 74: Test Integracyjny E2E Modułów Specjalistycznych, Symulatora Skrzyżowań 2D i Rezerwacji Jazd (`test/e2e/osk_practical_and_booking_e2e_test.dart`)

```text
ZADANIE:
Stwórz w `test/e2e/osk_practical_and_booking_e2e_test.dart` kompleksowy test End-to-End weryfikujący działanie nowych modułów z Paczki 3 (Prompty 51–71) w widoku laptopowym (`1440x900`).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
Test E2E musi zweryfikować:
1. **Laboratorium Skrzyżowań 2D (`OskInteractiveIntersectionLabScreen`) i Symulator Kontrolek (`OskDashboardWarningLightsSimulatorScreen`):**
   - Otwarcie symulatora skrzyżowań, wskazanie prawidłowej kolejności przejazdu pojazdów `1 → 2 → 3` na skrzyżowaniu z łamanym pierwszeństwem `D-1 + T-6a` i zaliczenie scenariusza.
   - Otwarcie wirtualnego kokpitu, kliknięcie czerwonej kontrolki ciśnienia oleju oraz rozwiązanie szybkiego quizu z kontrolek.
2. **Moduły Specjalistyczne (`Kat. A`, `Kat. C/D` z Tachografem, `Kat. T`) i Atlas Aut WORD (`Toyota Yaris IV / Hyundai i20`):**
   - Przełączenie między modułami specjalistycznymi i weryfikacja kalkulatora czasu pracy kierowcy (`4,5h jazdy -> 45 min przerwy`).
3. **Bramka Rezerwacji Jazd Praktycznych i Grafik Instruktora:**
   - Sprawdzenie, że przed zdaniem egzaminu wewnętrznego rezerwacja terminu jazdy w `OskStudentBookingScreen` jest zablokowana.
   - Po zdaniu egzaminu wewnętrznego (`>= 68/74 pkt`): zarezerwowanie 2-godzinnej jazdy przez kursanta, a następnie zatwierdzenie odbytej jazdy przez instruktora w `OskInstructorScheduleView` i weryfikacja wpisu w `Elektronicznej Karcie Przeprowadzonych Zajęć`.
4. **Generator Spersonalizowanej Oferty Handlowej dla Szkoły Jazdy (`OskSalesProposalGeneratorScreen`):**
   - Wpisanie nazwy docelowego OSK i wygenerowanie oferty A4 wraz z 10 działającymi kodami testowymi.
```

---

### - [ ] PROMPT 75: Master Release Certification (Prompty 01–75 Complete Audit)

```text
ZADANIE:
Przeprowadź finałową certyfikację wydawniczą całego projektu po ukończeniu wszystkich 75 promptów (Paczki 1, 2 i 3), potwierdzając 100% gotowość produktu B2C (App Store & Google Play) oraz B2B SaaS (Web Laptop 16:9 dla Ośrodków Szkolenia Kierowców).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. **Weryfikacja `queue.md`:**
   - Sprawdź, że wszystkie prompty `PROMPT 01` .. `PROMPT 74` mają status `- [x]`.
2. **Pełny Audyt Kodu i Testów:**
   - Uruchom `flutter analyze` — musi zakończyć się wynikiem **`No issues found!`** (`0` błędów, `0` ostrzeżeń).
   - Uruchom pełny zestaw testów w repozytorium: `flutter test --no-pub` — **100% testów jednostkowych, widżetowych, obciążeniowych i E2E musi przejść na zielono**.
3. **Weryfikacja Budowy Produkcyjnej na 3 Platformy:**
   - `flutter build web --release` (Wersja przeglądarkowa na laptopy kursantów i biura OSK),
   - `flutter build appbundle --release` (Paczka `.aab` do Google Play),
   - `flutter build ios --release --no-codesign` (Build produkcyjny do App Store).
4. Po pomyślnym przejściu wszystkich powyższych punktów oznacz `PROMPT 75` w `queue.md` jako `- [x]` i podsumuj gotowość platformy do sprzedaży szkołom jazdy.
```

---

## 📊 Tablica Postępu — Paczka 4 (Prompty 76–100): Głęboki Audyt Merytoryczny Bazy 3549 Pytań, Naprawa Przesuniętych Wyjaśnień, Uzupełnienie Tłumaczeń UA/EN/DE i Perfekcja Funkcjonalna

### BLOK J: Audyt i Naprawa Merytoryczna Bazy `assets/DANE1.csv` oraz `assets/pogrupowaneBazy/1..22.csv` (Zero Halucynacji i Sprzeczności!)
- [ ] **PROMPT 76:** Skaner Integralności Merytorycznej `tool/audit_questions_legal_integrity.dart` — automatyczne wykrycie wszystkich sprzeczności (`Ans=Tak` vs `Hint="Nie."`), rozjechanych wierszy (`ID=1181..1369` i in.), uciętych podpowiedzi oraz błędnie przypisanych działów tematycznych w `3549` pytaniach
- [ ] **PROMPT 77:** Naprawa rozjechanych wyjaśnień (`Podpowiedz`) i błędnie przypisanych kategorii (`Kategoria`) w `assets/DANE1.csv` (m.in. wiersze `120–139`, pytania o wypadki, światła, awarie i znaki przypisane omyłkowo do pierwszeństwa/rond)
- [ ] **PROMPT 78:** Eliminacja halucynacji kodeksowych w `Podpowiedz` w całym `DANE1.csv` — naprawa błędów prawnych (m.in. `ID=1523` znak `B-25` a motocykle jednośladowe, `ID=6852` limit autobusu na autostradzie 80/100 km/h zamiast 140 km/h, `ID=7065/7067` tramwaje i zniesiony limit nocny 60 km/h w obszarze zabudowanym, `ID=7241`, `ID=7383`)
- [ ] **PROMPT 79:** Walidacja krzyżowa `assets/DANE1.csv` z oficjalnym katalogiem Ministerstwa Infrastruktury (`assets/katalog_pytania_egzminacyjne_kandydat_01072024.xlsx`) — 100% zgodności oficjalnych numerów pytań, treści, odpowiedzi A/B/C, poprawnej odpowiedzi, wagi punktów `1/2/3`, przypisanych kategorii `A/B/C/D/T` i nazw plików multimedialnych
- [ ] **PROMPT 80:** Re-generacja i synchronizacja wszystkich 22 plików działowych `assets/pogrupowaneBazy/1..22.csv` z oczyszczonego `assets/DANE1.csv` — gwarancja 100% spójności między nauką działami a egzaminem państwowym oraz naprawa złamanych wierszy wieloliniowych (np. w `22.csv`)
- [ ] **PROMPT 81:** Uzupełnienie brakujących **1497 tłumaczeń na język ukraiński (`[UA]`)** w `assets/DANE1.csv` oraz `assets/pogrupowaneBazy/1..22.csv` — osiągnięcie 100% pokrycia pytań i odpowiedzi `A/B/C` we wszystkich 4 językach (`PL`, `EN`, `DE`, `UA`)
- [ ] **PROMPT 82:** Wielojęzyczny Silnik Wyjaśnień Kodeksowych (`MultilingualQuestionExplanationService`) — dynamiczne tłumaczenie i prezentacja wyjaśnień (`Podpowiedz`) oraz podstaw prawnych po angielsku (`EN`), niemiecku (`DE`) i ukraińsku (`UA`), aby obcokrajowiec nie widział polskich wyjaśnień po przełączeniu języka
- [ ] **PROMPT 83:** Dodanie konkretnych artykułów Ustawy Prawo o ruchu drogowym i Rozporządzenia w sprawie znaków i sygnałów drogowych (`LegalArticleCitationResolver`) do wyjaśnień pytań (np. *„Podstawa prawna: art. 20 ust. 1 / art. 26 ust. 1 Ustawy Prawo o ruchu drogowym”*)

### BLOK K: Audyt Merytoryczny Kompendium, AI Instruktora Offline, Top 100 Pułapek i Znaków Drogowych
- [ ] **PROMPT 84:** Audyt i rozbudowa `lib/features/ai_instructor/services/offline_word_knowledge.dart` — eliminacja zależności od surowych błędów CSV, weryfikacja 100% reguł prawnych stanu 2026 (piesi wchodzący na przejście, hulajnogi elektryczne, jazda na suwak, korytarz życia, recydywa, prędkości 24h w zabudowanym)
- [ ] **PROMPT 85:** Audyt merytoryczny `highway_code_cheatsheet_model.dart`, `intersection_lesson_model.dart` oraz `dashboard_light_model.dart` w `lib/features/knowledge/models/` — weryfikacja wszystkich tabel prędkości, odległości trójkąta ostrzegawczego, holowania, alkoholu, badań technicznych i okresów ważności punktów karnych
- [ ] **PROMPT 86:** Kuratorowany Audyt Merytoryczny Modułu **„Top 100 Pułapek Egzaminacyjnych WORD”** (`lib/features/learning/exam_traps_screen.dart`) — selekcja 100 prawdziwych najtrudniejszych pytań z bazy Ministerstwa z zweryfikowanym, autorskim omówieniem haczyka egzaminacyjnego
- [ ] **PROMPT 87:** Audyt Merytoryczny Fiszki & Szybka Powtórka (`lib/features/learning/flashcards_screen.dart`) — weryfikacja 100% fiszek pod kątem precyzji prawnej 2026 i powiązanie każdej fiszki z oficjalnym znakiem SVG 1:1
- [ ] **PROMPT 88:** Naprawa `QuestionRepository` (`lib/data/repositories/question_repository.dart`) pod `Flutter Web` — bezpieczne zastąpienie `Isolate.run` na przeglądarkach (`kIsWeb`) bez blokowania głównego wątku UI + indeks odwrócony (Full-Text Search O(1)) dla błyskawicznej wyszukiwarki pytań

### BLOK L: Funkcjonalna Perfekcja Systemu, Tryb Wykładowcy (Weryfikacja Pytań), Polski Język Migowy (PJM) i Wielki Finał 100/100
- [ ] **PROMPT 89:** System Weryfikacji i Korygowania Wyjaśnień przez Wykładowcę OSK (`OskLecturerNoteOverrideService`) — wykładowca szkoły jazdy może dodać własną „Notatkę Wykładowcy Twojego OSK” do dowolnego pytania z bazy Ministerstwa, widoczną dla wszystkich kursantów jego szkoły!
- [ ] **PROMPT 90:** Wsparcie dla **Polskiego Języka Migowego (PJM)** (`PjmSignLanguageMediaSupport` na bazie kolumn `9..12` z oficjalnej bazy CSV: `pjmXXXX.wmv/.mp4`) oraz pełny tryb dla osób słabosłyszących i z dysleksją (czcionka przyjazna dysleksji, podwyższony kontrast, lektor TTS)
- [ ] **PROMPT 91:** Zaawansowana Wyszukiwarka Pytań i Przepisów dla Wykładowcy i Kursanta (`lib/features/learning/question_search_screen.dart`) — wyszukiwanie po oficjalnym numerze pytania Ministerstwa (`ID`), kodzie znaku (`A-7`, `B-36`), kategorii prawa jazdy (`A/B/C/D/T`), wadze punktowej (`3/2/1 pkt`) i typie pytania (`Podstawowe TAK/NIE` vs `Specjalistyczne A/B/C`)
- [ ] **PROMPT 92:** Tryb „Egzamin Celowany z Wybranych Działów / Tylko Pytania za 3 Punkty” (`CustomExamBuilderScreen` w `lib/features/exam/`) — możliwość ułożenia własnego egzaminu (np. *„Tylko pytania za 3 punkty – o najwyższym ryzyku oblania w WORD”* albo *„Egzamin tylko ze Skrzyżowań i Znaków”*)
- [ ] **PROMPT 93:** Statystyki Predykcyjne Zdania Egzaminu Państwowego w WORD (`WordPassProbabilityCalculator` w `lib/features/profile/`) — matematyczny wskaźnik gotowości (`0..100% Szans na Zdanie za 1. Razem`) oparty na wynikach z 22 działów, wadze pytań 3-punktowych i stabilności ostatnich 5 symulacji WORD
- [ ] **PROMPT 94:** Tryb „Symulacja Stresu Egzaminacyjnego WORD (Hardcore Exam Mode)” — realistyczne odgłosy sali egzaminacyjnej WORD, brak możliwości wcześniejszego zakończenia przed 32. pytaniem, losowanie najtrudniejszych wariantów pytań 3-punktowych z *Top 100 Pułapek*
- [ ] **PROMPT 95:** Automatyczny Strażnik Spójności Danych przy Starcie (`DatabaseStartupSelfCheckService`) — mikro-walidacja spójności `QuestionRepository`, `ProgressRepository`, `OskCourseRepository` i `SubscriptionService` chroniąca przed uszkodzeniem pamięci `SharedPreferences` / `IndexedDB`
- [ ] **PROMPT 96:** Odchudzenie Paczki Produkcyjnej i Czyszczenie Niepotrzebnych Zasobów (`AssetBundleSizeOptimizer`) — wykluczenie surowych plików roboczych `.xlsx` z bundla produkcyjnego aplikacji (oszczędność ~4 MB w APK/IPA/Web) przy zachowaniu ich w katalogu `tool/reference_data/`
- [ ] **PROMPT 97:** Kompleksowy Test Automatyczny Poprawności Merytorycznej Wszystkich 3549 Pytań (`test/data/questions_legal_and_linguistic_audit_test.dart`) — strażnik CI/CD blokujący jakąkolwiek sprzeczność `Tak/Nie`, puste tłumaczenie `PL/EN/DE/UA`, brakujący plik znaku SVG lub niezgodność z tablicą prędkości PoRD 2026
- [ ] **PROMPT 98:** Pełny Audyt UX/UI na 5 Rozdzielczościach (`iPhone SE`, `iPhone 16 Pro Max`, `Android 1080x1920`, `iPad Pro 13"`, `Laptop 1440x900 16:9`) — automatyczny test wykrywający jakiekolwiek błędy `RenderFlex overflowed` na wszystkich ekranach aplikacji
- [ ] **PROMPT 99:** Dokumentacja Handlowa i Wdrożeniowa dla Właściciela Systemu (`OSK_B2B_SALES_PLAYBOOK.md`) — gotowe skrypty rozmów telefonicznych z właścicielami OSK, szablony maili, cennik hurtowy, wzór umowy B2B/RODO i instrukcja obsługi Panelu Kierownika
- [ ] **PROMPT 100:** 🏆 WIELKI FINAŁ 100/100 — Master Certification & Golden Build (`Web + Android .aab + iOS`) — weryfikacja wszystkich 100 odhaczonych promptów w `queue.md`, 100% zielonych testów i pełna gotowość do podboju rynku szkół jazdy w Polsce

---

## 🛠️ SZCZEGÓŁOWE SPECYFIKACJE PROMPTÓW — PACZKA 4 (76–100)

---

### - [ ] PROMPT 76: Skaner Integralności Merytorycznej `tool/audit_questions_legal_integrity.dart` dla wszystkich 3549 pytań

```text
ZADANIE:
Stwórz w `tool/audit_questions_legal_integrity.dart` zaawansowany skaner merytoryczny i strukturalny bazy pytań `assets/DANE1.csv` oraz `assets/pogrupowaneBazy/1..22.csv`, który automatycznie wykrywa wszystkie anomalie, sprzeczności i braki w 3549 pytaniach egzaminacyjnych.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Skaner musi analizować każdy z 3549 wierszy `assets/DANE1.csv` oraz każdy z 22 plików `assets/pogrupowaneBazy/1..22.csv` pod kątem 7 kategorii błędów:
   - **Błąd K1 (Sprzeczność logiczna Tak/Nie):** poprawna odpowiedź w kolumnie 6 to `Tak`, a wyjaśnienie w kolumnie 27 (`Podpowiedz`) zaczyna się od `"Nie."` (lub odwrotnie: odpowiedź `Nie`, a wyjaśnienie zaczyna się od `"Tak."`).
   - **Błąd K2 (Przesunięcie / Rozjazd tematyczny wyjaśnienia względem pytania):** treść pytania mówi np. o wypadku drogowym, światłach, awarii motocykla czy ciągniku rolniczym, a w `Podpowiedz` znajdują się słowa z zupełnie innego pytania (np. o rondzie, tramwaju wyjeżdżającym z pętli, autobusie, drodze wewnętrznej `D-47` — jak w wierszach `120–139`, `ID=1181..1369`!).
   - **Błąd K3 (Błędnie przypisana Kategoria tematyczna w kolumnie 26):** pytanie o postępowanie w razie wypadku, światła zewnętrzne lub znaki ostrzegawcze/zakazu ma przypisaną nieadekwatną kategorię (np. `Pierwszeństwo przejazdu` lub `Włączanie się do ruchu`).
   - **Błąd K4 (Halucynacje i nieaktualne przepisy PoRD):** wykrywanie w kolumnie `Podpowiedz` podejrzanych sformułowań prawnych (np. limit `140 km/h` dla autobusu w `ID=6852`; twierdzenie, że `B-25` zakazuje wyprzedzania motocykli jednośladowych w `ID=1523`; stare ograniczenie `60 km/h` w godzinach `23:00–5:00` w obszarze zabudowanym; twierdzenie, że `B-33` nie dotyczy tramwajów w `ID=7067`).
   - **Błąd K5 (Ucięte lub puste wyjaśnienia):** `Podpowiedz` krótsza niż 30 znaków (np. samo `"60 km/h."` w `ID=7780`).
   - **Błąd K6 (Brakujące tłumaczenia wielojęzyczne):** brak treści pytania lub odpowiedzi A/B/C w językach `ENG` (kolumny 13–16), `DE` (kolumny 17–20) oraz `UA` (kolumny 21–24 — obecnie 1497 braków!).
   - **Błąd K7 (Złamane linie CSV i niespójność `DANE1.csv` vs `1..22.csv`):** wiersze ze znakiem nowej linii wewnątrz pola tekstowego lub różnice między `DANE1.csv` a plikami `1..22.csv`.
2. Skrypt ma zapisywać szczegółowy raport JSON/Markdown w `build/audit_reports/questions_integrity_report.json` oraz wypisywać dokładną listę ID pytań do naprawy w kolejnych promptach.
3. Napisz test jednostkowy `test/data/audit_questions_scanner_test.dart` uruchamiający logikę skanera.
```

---

### - [ ] PROMPT 77: Naprawa rozjechanych wyjaśnień (`Podpowiedz`) i błędnie przypisanych kategorii (`Kategoria`) w `assets/DANE1.csv`

```text
ZADANIE:
Napraw w `assets/DANE1.csv` wszystkie wiersze, w których kolumna `Podpowiedz` (kolumna 27) oraz `Kategoria` (kolumna 26) uległy przesunięciu lub dotyczą innego pytania (w szczególności blok wierszy `120–139` / `ID=1181..1369` oraz wszystkie inne wykryte przez skaner z Promptu 76).

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE:
1. Dla każdego pytania ze zidentyfikowanym rozjazdem (`ID=1181`, `1202`, `1203`, `1252`, `1258`, `1259`, `1262`, `1264`, `1278`, `1292`, `1319`, `1323`, `1336`, `1337`, `1338`, `1339`, `1344`, `1366`, `1368`, `1369`, `893`, `947` oraz wszystkich pozostałych wykrytych w raporcie K1/K2/K3):
   - Przeczytaj dokładną treść pytania (`Pytanie`), warianty odpowiedzi (`A/B/C`) oraz oficjalną poprawną odpowiedź Ministerstwa (`Poprawna odp`),
   - Przypisz właściwą kategorię tematyczną z kanonicznej listy 22 działów (`dashboardThematicCategories`), np.:
     - Pytania o wypadek z rannym i nieusuwanie pojazdu (`ID=1252`, `7241`) -> `Postępowanie w razie wypadku` (lub `Holowanie i awarie` dla awarii pojazdu `ID=1258, 1259, 1262, 1264, 1278`),
     - Pytania o używanie świateł (`ID=1319, 1323`) -> `Używanie świateł i sygnałów dźwiękowych`,
     - Pytania o znaki ostrzegawcze (`ID=1202, 1203`) -> `Znaki ostrzegawcze`,
     - Pytania o znak zakazu ruchu (`ID=1366`) -> `Znaki zakazu`,
   - Napisz precyzyjne, w 100% zgodne z Prawem o ruchu drogowym wyjaśnienie (`Podpowiedz`), zaczynające się spójnie z poprawną odpowiedzią (`"Tak. ..."` dla odpowiedzi `Tak`; `"Nie. ..."` dla odpowiedzi `Nie`) i tłumaczące dokładnie przepis prawny dotyczący TEGO pytania!
2. Po naprawie uruchom skaner `tool/audit_questions_legal_integrity.dart` i potwierdź, że liczba błędów kategorii K1 (sprzeczności `Tak`/`Nie`) oraz K2 (rozjechane wyjaśnienia) w `assets/DANE1.csv` spadła do **ZERA (`0`)**!
3. Napisz test `test/data/zero_contradictory_hints_test.dart`, który sprawdza wszystkie 3549 pytań w `assets/DANE1.csv` i gwarantuje, że żadne pytanie z odpowiedzią `Tak` nie ma wyjaśnienia zaczynającego się od `Nie.` (i odwrotnie).
```

---

### - [ ] PROMPT 78: Eliminacja halucynacji kodeksowych i nieaktualnych przepisów w `Podpowiedz` w całym `assets/DANE1.csv`

```text
ZADANIE:
Przeprowadź głęboką korektę merytoryczną wyjaśnień (`Podpowiedz`) we wszystkich 3549 pytaniach w `assets/DANE1.csv`, usuwając wszystkie błędy kodeksowe, nieaktualne przepisy oraz ucięte podpowiedzi (`< 30 znaków`).

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE (STAN PRAWNY 2026):
1. Napraw konkretne błędy merytoryczne zidentyfikowane w audycie:
   - **`ID=1523` (Znak `B-25` Zakaz wyprzedzania):** Poprawna odpowiedź to `Tak` (kierując motocyklem wielośladowym MASZ PRAWO wyprzedzić motocykl jednośladowy za znakiem `B-25`). Wyjaśnij precyzyjnie: *„Tak. Znak B-25 zabrania kierującym pojazdami silnikowymi wyprzedzania wyłącznie pojazdów silnikowych WIELOŚLADOWYCH. Wyprzedzenie motocykla jednośladowego jest więc dozwolone.”*
   - **`ID=6852` (Prędkość autobusu na autostradzie):** Poprawna odpowiedź to `C (80 km/h)`. Usuń błędne zdanie o limicie 140 km/h dla autobusu do 3,5 t! Wyjaśnij precyzyjnie: *„Zgodnie z art. 20 ust. 2 pkt 2 Prawa o ruchu drogowym maksymalna dopuszczalna prędkość autobusu na autostradzie i drodze ekspresowej wynosi 80 km/h (lub 100 km/h wyłącznie dla autobusu spełniającego dodatkowe warunki techniczne określone w przepisach).”*
   - **`ID=7065` oraz `ID=7067` (Prędkość tramwaju w obszarze zabudowanym):** Usuń błędną informację, jakoby znak `B-33` nie dotyczył tramwajów! Wyjaśnij precyzyjnie zasady prędkości w obszarze zabudowanym (`D-42` = 50 km/h przez całą dobę 24h, chyba że znak `B-33` stanowi inaczej, z uwzględnieniem specyfiki torowiska).
   - **`ID=7241` (Wypadek drogowy z rannymi — art. 44 ust. 2 pkt 2 PoRD):** Poprawna odpowiedź to `Nie` (w razie wypadku z rannym lub zabitym NIE WOLNO podejmować czynności mogących utrudnić ustalenie przebiegu wypadku ani przestawiać pojazdów!).
   - **`ID=7383` (Zatrzymanie/postój przy lewej krawędzi jezdni — art. 46 ust. 4 PoRD):** Poprawna odpowiedź to `Tak` (na obszarze zabudowanym na drodze jednojezdniowej dwukierunkowej o małym ruchu dopuszcza się zatrzymanie i postój pojazdu samochodowego o DMC do 2,5 t także przy lewej krawędzi jezdni!).
   - **`ID=7780` oraz wszystkie 19 pytań z uciętą podpowiedzią (`< 30 znaków`, np. samo `"60 km/h."`):** Rozwiń każde z tych 19 wyjaśnień w pełne, dwuzdaniowe uzasadnienie prawne tłumaczące kursantowi, z czego wynika poprawna odpowiedź.
2. Przeskanuj wszystkie pozostałe opisy pod kątem aktualnych przepisów 2026:
   - Obszar zabudowany: `50 km/h` przez całą dobę (0:00–24:00),
   - Strefa zamieszkania (`D-40`): `20 km/h`, pierwszeństwo pieszego na całej szerokości drogi, zakaz postoju poza wyznaczonymi miejscami,
   - Pieszy wchodzący na przejście dla pieszych (`D-6`): ma pierwszeństwo przed pojazdem (z wyjątkiem tramwaju, przed którym pieszy ma pierwszeństwo dopiero gdy znajduje się już na przejściu!),
   - Bezpieczny odstęp na autostradzie i drodze ekspresowej: minimum połowa aktualnej prędkości wyrażona w metrach (`v / 2`).
3. Napisz test `test/data/legal_accuracy_2026_test.dart` weryfikujący poprawne wyjaśnienia powyższych pytań kontrolnych oraz brak uciętych podpowiedzi (`< 30 znaków`) w całym `DANE1.csv`.
```

---

### - [ ] PROMPT 79: Walidacja krzyżowa `assets/DANE1.csv` z oficjalnym katalogiem Ministerstwa (`katalog_pytania_egzminacyjne_kandydat_01072024.xlsx`)

```text
ZADANIE:
Przeprowadź automatyczną walidację krzyżową pliku `assets/DANE1.csv` względem oficjalnego pliku referencyjnego Ministerstwa Infrastruktury znajdującego się w repozytorium (`assets/katalog_pytania_egzminacyjne_kandydat_01072024.xlsx` / `assets/pytaniaNaukaJazdy.xlsx`).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Napisz skrypt weryfikujący `tool/verify_against_ministry_catalog.dart` (lub skrypt pomocniczy Python + test Dart), który porównuje po oficjalnym `Numer pytania`:
   - Treść pytania po polsku (`Pytanie`),
   - Treść odpowiedzi `A`, `B`, `C` (dla pytań specjalistycznych),
   - Oficjalną poprawną odpowiedź (`Tak` / `Nie` / `A` / `B` / `C`),
   - Przypisane kategorie uprawnień (`A,B,C,D,T,AM,A1,A2,B1,C1,D1,PT`),
   - Wagę punktową pytania (`1`, `2` lub `3` punkty),
   - Nazwę pliku multimedialnego (`Media` – `.jpg` / `.mp4` / `.wmv`).
2. Jeśli w `DANE1.csv` jakiekolwiek pytanie ma przekręconą wagę punktową (`1/2/3`), brakującą kategorię prawa jazdy lub literówkę w poprawnej odpowiedzi względem oficjalnego katalogu Ministerstwa, skrypt automatycznie koryguje je do 100% zgodności z katalogiem rządowym.
3. Napisz test jednostkowy `test/data/ministry_catalog_consistency_test.dart` potwierdzający, że każde z 3549 pytań ma poprawną wagę punktową (`1`, `2` lub `3`), niepustą kategorię prawa jazdy oraz poprawny format odpowiedzi (`Tak`/`Nie` dla podstawowych, `A`/`B`/`C` dla specjalistycznych).
```

---

### - [ ] PROMPT 80: Re-generacja i synchronizacja 22 plików działowych `assets/pogrupowaneBazy/1..22.csv` z oczyszczonego `assets/DANE1.csv`

```text
ZADANIE:
Zsynchronizuj i przebuduj wszystkie 22 pliki działowe `assets/pogrupowaneBazy/1.csv` .. `22.csv` na podstawie oczyszczonego i zweryfikowanego merytorycznie pliku `assets/DANE1.csv`.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Napisz deterministyczny skrypt `tool/rebuild_thematic_csvs.dart`, który:
   - Wczytuje oczyszczony `assets/DANE1.csv` (po naprawach z Promptów 77–79),
   - Usuwa wszelkie złamane znaki nowej linii `\n` wewnątrz pojedynczych pól tekstowych (tak jak w dawnym `22.csv` linie 100–101), tak aby każdy wiersz pliku CSV odpowiadał dokładnie jednemu pytaniu,
   - Rozdziela wszystkie 3549 pytań do odpowiednich plików `assets/pogrupowaneBazy/1.csv` .. `22.csv` ściśle według kanonicznej listy `dashboardThematicCategories` (`1.csv` = *Znaki ostrzegawcze*, `2.csv` = *Znaki zakazu*, ..., `22.csv` = *Holowanie i awarie*),
   - Gwarantuje, że każde pytanie w `1..22.csv` ma identyczną treść, poprawną odpowiedź, tłumaczenia i zweryfikowane wyjaśnienie `Podpowiedz` jak w `DANE1.csv`.
2. Napisz test `test/data/thematic_csv_sync_test.dart`, który wczytuje `QuestionRepository` i sprawdza, że:
   - Suma pytań we wszystkich 22 działach jest w 100% spójna z `DANE1.csv`,
   - Żadne pytanie o wypadek lub światła nie znajduje się omyłkowo w dziale *Pierwszeństwo przejazdu*,
   - Żaden z 22 plików CSV nie zawiera złamanych wierszy ani pustych wyjaśnień.
```

---

### - [ ] PROMPT 81: Uzupełnienie brakujących 1497 tłumaczeń na język ukraiński (`[UA]`) w bazie pytań CSV

```text
ZADANIE:
Uzupełnij brakujące **1497 tłumaczeń na język ukraiński (`Pytanie [UA]`, `Odpowiedź A [UA]`, `Odpowiedź B [UA]`, `Odpowiedź C [UA]` — kolumny 21–24)** w `assets/DANE1.csv` oraz `assets/pogrupowaneBazy/1..22.csv`, tak aby 100% z 3549 pytań posiadało kompletne tłumaczenia we wszystkich 4 językach (`PL`, `EN`, `DE`, `UA`).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dlaczego to kluczowe dla szkół jazdy (OSK):
   - Obecnie w `DANE1.csv` `1497` z `3549` pytań ma puste kolumny ukraińskie (`21..24`), przez co kursant z Ukrainy w prawie połowie pytań widział fallback po polsku!
2. Napisz narzędzie `tool/complete_ukrainian_translations.dart` (wraz ze słownikiem terminologii kodeksu drogowego PL/EN -> UA: *obszar zabudowany = населений пункт*, *droga z pierwszeństwem = головна дорога*, *ustąpić pierwszeństwa = дати дорогу*, *skrzyżowanie równorzędne = перехрестя рівнозначних доріг*, *strefa zamieszkania = житлова зона*, *autostrada = автомагістраль*, *droga ekspresowa = дорога для автомобілів*, *przejście dla pieszych = пішохідний перехід*, *tramwaj = трамвай* itd.), które:
   - Dla każdego z 1497 wierszy z pustym `Pytanie [UA]` (lub brakującymi odpowiedziami `A/B/C [UA]` w pytaniach specjalistycznych) generuje dokładne, naturalne tłumaczenie ukraińskie na podstawie polskiej i angielskiej treści pytania z tego samego wiersza,
   - Zapisuje uzupełnione wiersze do `assets/DANE1.csv` i re-synchronizuje `assets/pogrupowaneBazy/1..22.csv`.
3. Napisz test jednostkowy `test/data/four_languages_100_percent_coverage_test.dart`, który sprawdza wszystkie 3549 pytań w `QuestionRepository` i wymaga, aby `missingEn == 0`, `missingDe == 0` oraz **`missingUa == 0`**!
```

---

### - [ ] PROMPT 82: Wielojęzyczny Silnik Wyjaśnień Kodeksowych (`MultilingualQuestionExplanationService` — `PL / EN / DE / UA`)

```text
ZADANIE:
Stwórz w `lib/core/localization/multilingual_question_explanation_service.dart` serwis zapewniający wyświetlanie wyjaśnień pytań (`question.explanation`) oraz wskazówek prawnych w wybranym przez kursanta języku (`PL`, `EN`, `DE`, `UA`).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Problem do rozwiązania:
   - Kolumna 27 (`Podpowiedz`) w plikach CSV jest zapisana wyłącznie po polsku. Gdy kursant z Ukrainy, Wielkiej Brytanii lub Niemiec przełącza język aplikacji na `UA`, `EN` lub `DE`, treść pytania zmienia język, ale wyjaśnienie pod pytaniem nadal wyświetla się wyłącznie po polsku!
2. Jak działa `MultilingualQuestionExplanationService`:
   - Udostępnia metodę `String localizedExplanationFor(QuestionModel question, AppLanguage language)`:
     - Dla `AppLanguage.pl`: zwraca zweryfikowane polskie wyjaśnienie wraz z podstawą prawną.
     - Dla `AppLanguage.en`, `AppLanguage.de`, `AppLanguage.uk`:
       - Tłumaczy strukturę wyjaśnienia polskiego (*„Tak. …” / „Nie. …”*, nazwy znaków drogowych `A-1..T-34` na bazie wielojęzycznych nazw z `road_signs_pl.json` `nameEn`/`nameDe`/`nameUk`, kluczowe zwroty kodeksowe i limity prędkości) na język docelowy kursanta ORAZ opcjonalnie wyświetla w nawiasie polską nazwę znaku/przepisu, aby obcokrajowiec zapamiętał polskie oznaczenie!
3. Zintegruj `MultilingualQuestionExplanationService` w:
   - `lib/features/learning/question_screen.dart` (`lib/ekranPytania.dart`),
   - `lib/features/exam/exam_results_screen.dart`,
   - `lib/features/learning/exam_traps_screen.dart`,
   - `lib/features/ai_instructor/services/ai_instructor_service.dart`.
4. Napisz test jednostkowy `test/core/multilingual_question_explanation_test.dart` sprawdzający wyjaśnienia dla wszystkich 4 języków (`PL`, `EN`, `DE`, `UA`).
```

---

### - [ ] PROMPT 83: Dodanie artykułów Prawa o ruchu drogowym do wyjaśnień (`LegalArticleCitationResolver`)

```text
ZADANIE:
Stwórz w `lib/features/knowledge/services/legal_article_citation_resolver.dart` serwis automatycznie przypisujący do każdego pytania egzaminacyjnego dokładną podstawę prawną z **Ustawy z dnia 20 czerwca 1997 r. – Prawo o ruchu drogowym (Dz.U. 2024/2026)** oraz **Rozporządzenia w sprawie znaków i sygnałów drogowych**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dlaczego wykładowcy OSK to uwielbiają:
   - Podczas wykładu w szkole jazdy lub gdy kursant kłóci się z wynikiem pytania (*„Ale dlaczego nie mogę tu wyprzedzić?!”*), wykładowca potrzebuje konkretnego artykułu ustawy, który zamyka dyskusję w 2 sekundy.
2. `LegalArticleCitationResolver` mapuje kategorię pytania, wykryte znaki oraz słowa kluczowe na oficjalny przepis prawny, m.in.:
   - `Art. 3 i Art. 4 PoRD` — zasada ostrożności, szczególnej ostrożności i ograniczonego zaufania,
   - `Art. 5 PoRD` — hierarchia ważności na drodze (1. Kierujący ruchem → 2. Sygnalizacja świetlna → 3. Znaki drogowe → 4. Przepisy ogólne),
   - `Art. 16 PoRD` — ruch prawostronny,
   - `Art. 17 i Art. 18 PoRD` — włączanie się do ruchu i ułatwianie wjazdu autobusowi w obszarze zabudowanym,
   - `Art. 19 i Art. 20 PoRD` — prędkość bezpieczna, dopuszczalne limity prędkości i bezpieczny odstęp na autostradzie/ekspresowej (`v/2`),
   - `Art. 22 PoRD` — zmiana kierunku jazdy lub pasa ruchu (в tym jazda na suwak `Art. 22 ust. 4a`),
   - `Art. 23 PoRD` — wymijanie, omijanie i cofanie,
   - `Art. 24 PoRD` — wyprzedzanie i zakazy wyprzedzania,
   - `Art. 25 PoRD` — przecinanie się kierunków ruchu (skrzyżowania i pierwszeństwo tramwaju),
   - `Art. 26 i Art. 27 PoRD` — obowiązki wobec pieszych i rowerzystów,
   - `Art. 28 PoRD` — przejazdy kolejowe,
   - `Art. 29 i Art. 30 PoRD` — sygnały dźwiękowe i jazda w warunkach zmniejszonej przejrzystości powietrza,
   - `Art. 31 PoRD` — holowanie,
   - `Art. 44 PoRD` — obowiązki uczestnika wypadku drogowego,
   - `Art. 46–49 PoRD` — zatrzymanie i postój,
   - `Art. 51–52 PoRD` — używanie świateł zewnętrznych,
   - `Rozporządzenie Ministrów Infrastruktury oraz SWiA w sprawie znaków i sygnałów drogowych (§ 15..§ 108)` — dla pytań ze znakami `A..T`, `P-*` i sygnalizatorami `S-1..S-7`.
3. Wyświetl elegancką pigułkę podstawy prawnej (np. `⚖️ Podstawa prawna: Art. 24 ust. 7 pkt 3 Ustawy – Prawo o ruchu drogowym`) pod wyjaśnieniem każdego pytania oraz w karcie AI Instruktora.
4. Napisz test jednostkowy `test/features/knowledge/legal_article_citation_resolver_test.dart`.
```

---

### - [ ] PROMPT 84: Audyt i rozbudowa `offline_word_knowledge.dart` (AI Instruktor 100% zgodny z PoRD 2026)

```text
ZADANIE:
Przeprowadź pełny audyt merytoryczny i rozbudowę bazy wiedzy AI Instruktora w `lib/features/ai_instructor/services/offline_word_knowledge.dart` oraz `ai_instructor_service.dart`.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE I TECHNICZNE:
1. Zweryfikuj wszystkie reguły w `offline_word_knowledge.dart` pod kątem aktualnego stanu prawnego 2026:
   - Upewnij się, że w żadnej regule nie ma nieaktualnych limitów prędkości (np. starego 60 km/h w nocy), błędnych stawek punktów karnych (obecnie max 15 pkt za pojedyncze wykroczenie, ważność punktów: 1 rok od opłacenia grzywny!) ani błędnych interpretacji znaków.
2. Rozbuduj `OfflineRuleBasedAiInstructorService` o **Strukturalną Odpowiedź Ekspercką 4-Krokową**:
   - Gdy kursant klika *„✨ Zapytaj AI Instruktora”* (lub zadaje własne pytanie na czacie):
     1. **🎯 Werdykt i Haczyk w 1 zdaniu:** dlaczego poprawna odpowiedź to `TAK`/`NIE`/`A`/`B`/`C` i na co egzaminatorzy WORD próbują tu złapać kursanta,
     2. **🛑 Znaki i Sygnały w tej sytuacji:** automatyczne powiązanie z `QuestionSignLinkerService` (wyjaśnienie znaczenia każdego znaku widocznego w pytaniu),
     3. **⚖️ Przepis Prawa o ruchu drogowym:** konkretny artykuł z `LegalArticleCitationResolver`,
     4. **🚗 Wskazówka Praktyczna do Auta (od Instruktora OSK):** jak zachować się w tej samej sytuacji na egzaminie praktycznym w mieście!
3. Napisz test jednostkowy `test/features/ai_instructor/offline_word_knowledge_audit_test.dart` testujący odpowiedzi AI Instruktora na 25 najbardziej podchwytliwych pytań z różnych działów.
```

---

### - [ ] PROMPT 85: Audyt merytoryczny Kompendium (`highway_code_cheatsheet_model.dart`, `intersection_lesson_model.dart`, `dashboard_light_model.dart`)

```text
ZADANIE:
Przeprowadź pełny audyt merytoryczny wszystkich modeli wiedzy w `lib/features/knowledge/models/` (`highway_code_cheatsheet_model.dart`, `intersection_lesson_model.dart`, `dashboard_light_model.dart`) i rozbuduj je o brakujące tabele egzaminacyjne 2026.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE:
1. Zweryfikuj i uzupełnij w `highway_code_cheatsheet_model.dart`:
   - **Kompletną Tabelę Dopuszczalnych Prędkości w Polsce 2026** dla wszystkich kategorii (`Samochód osobowy, motocykl, ciężarowy do 3,5 t`, `Zespół pojazdów z przyczepą`, `Samochód ciężarowy > 3,5 t i autobus`, `Autobus spełniający dodatkowe warunki techniczne – 100 km/h na autostradzie i ekspresowej`, `Ciągnik rolniczy – 30 km/h`, `Pojazd wolnobieżny – 25 km/h`, `Hulajnoga elektryczna i UTO – 20 km/h`),
   - **Tabelę Odległości Ustawiania Trójkąta Ostrzegawczego i Świateł Awaryjnych** (Autostrada i ekspresowa: `100 m` za pojazdem + zawsze światła awaryjne; Poza obszarem zabudowanym: `30–50 m` za pojazdem; Obszar zabudowany: za pojazdem lub na nim na wysokości do 1 m),
   - **Tabelę Wymiarów,Odległości Zakazów Zatrzymywania (`Art. 49 PoRD`)**:
     - `10 m` przed i za przejściem dla pieszych, przejazdem dla rowerzystów, skrzyżowaniem, przejazdem kolejowym i tramwajowym (na drodze dwukierunkowej o 1 pasie: `10 m` przed przejściem/przejazdem, a za nim dozwolone!),
     - `15 m` od słupka lub tablicy przystanku komunikacji publicznej (oraz na całej długości zatoki!),
     - `1,5 m` minimalnej szerokości chodnika pozostawionej dla pieszych przy parkowaniu na chodniku,
   - **Tabelę Limitów Alkoholu, Badań Technicznych (`3 – 2 – 1 rok`) i Punktów Karnych (`20 pkt` młody kierowca / `24 pkt` pozostali)**.
2. Napisz test jednostkowy `test/features/knowledge/highway_code_legal_audit_test.dart` weryfikujący dokładne liczby i limity w modelach wiedzy.
```

---

### - [ ] PROMPT 86: Kuratorowany Audyt Merytoryczny Modułu „Top 100 Pułapek Egzaminacyjnych WORD” (`exam_traps_screen.dart`)

```text
ZADANIE:
Przeprowadź audyt i udoskonalenie modułu **„Top 100 Pułapek Egzaminacyjnych WORD”** (`lib/features/learning/exam_traps_screen.dart`), gwarantując, że wszystkie 100 pytań w tym module to najbardziej zdradliwe, 3- i 2-punktowe pytania z oficjalnej bazy Ministerstwa z bezbłędnym omówieniem pułapki.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE I MERYTORYCZNE:
1. Sprawdź algorytm doboru 100 pułapek w `exam_traps_screen.dart`:
   - Każda z 100 pułapek musi być powiązana z konkretnym **Typem Pułapki WORD (`WordTrapCategory`)**:
     1. *„Tramwaj vs Sygnalizacja i Rondo”*,
     2. *„Łamane pierwszeństwo D-1/A-7 + T-6a/c (dwóch na głównej / dwóch na podporządkowanej)”*,
     3. *„Zielona strzałka S-2 (obowiązek zatrzymania przed sygnalizatorem!)”*,
     4. *„Znaki zakazu B-25 (motocykl jednośladowy), B-21 vs B-23, B-35 vs B-36”*,
     5. *„Wyprzedzanie z prawej strony (2 pasy vs 3 pasy poza miastem)”*,
     6. *„Prędkości holowania (30 / 60 km/h) i pojazdu z przyczepą (70 / 80 km/h)”*,
     7. *„Pierwsza pomoc RKO (30:2, dzieci 5 wdechów, zdejmowanie kasku)”*,
     8. *„Podwójny obraz na wideo (zasłonięty znak lub pieszy wchodzący zza autobusu)”*.
2. Dodaj w `ExamTrapsScreen`:
   - Filtrowanie pułapek po 8 powyższych kategoriach haczyków,
   - Licznik **„Opanowane Pułapki: X / 100”** zintegrowany bezpośrednio z bramką **„Przepustka do Auta”** (`OskCourseRoadmapScreen` z Promptu 23),
   - Tryb **„🔥 Egzamin z Samych Pułapek (32 najtrudniejsze pytania)”**.
3. Napisz test widżetowy `test/features/learning/exam_traps_curated_audit_test.dart`.
```

---

### - [ ] PROMPT 87: Audyt Merytoryczny Fiszek (`flashcards_screen.dart`) i integracja z oficjalnymi znakami SVG 1:1

```text
ZADANIE:
Przeprowadź audyt merytoryczny modułu Fiszek (`lib/features/learning/flashcards_screen.dart`), wzbogacając każdą fiszkę o oficjalną podstawę prawną, powiązany znak drogowy SVG 1:1 (`RoadSignBadge`) oraz algorytm powtórek rozłożonych w czasie (Spaced Repetition – Leitner / SM-2).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Zweryfikuj 100% fiszek pod kątem zgodności z PoRD 2026.
2. Na każdej fiszce, która dotyczy znaku drogowego lub skrzyżowania:
   - Wyświetl na awersie i rewersie oficjalną wektorową tarczę znaku (`RoadSignBadge` z `assets/signs_svg/`),
   - Na rewersie dodaj pigułkę `⚖️ Podstawa prawna` oraz `⚠️ Pułapka WORD`.
3. Dodaj 3 poziomy opanowania fiszki (`🔴 Nie pamiętam – powtórz za chwilę`, `🟡 Kojarzę – powtórz jutro`, `🟢 Umiem na 100%`) z trwałym zapisem postępu w `SharedPreferences` i synchronizacją w `OskCloudSyncService`.
4. Napisz test widżetowy `test/features/learning/flashcards_legal_and_svg_test.dart`.
```

---

### - [ ] PROMPT 88: Naprawa `QuestionRepository` pod `Flutter Web` (eliminacja awarii `Isolate.run`) + Indeks Full-Text Search O(1)

```text
ZADANIE:
Napraw w `lib/data/repositories/question_repository.dart` krytyczną blokadę pod `Flutter Web` związaną z `Isolate.run` oraz dodaj błyskawiczny indeks wyszukiwania pełnotekstowego i filtrowania po kodach znaków.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. **Bezpieczne parsowanie CSV na `Flutter Web` i Mobile (`_runParseDatabase`):**
   - W `lib/data/repositories/question_repository.dart` (linie 116 i 140) obecnie wywoływane jest bezpośrednio `Isolate.run(() => _parseDatabaseInIsolate(mainCsv, thematicCsvs))`.
   - Na `Flutter Web` (`kIsWeb`) `Isolate.run` rzuca `UnsupportedError`. Zastąp je pomocnikiem:
     - Gdy `kIsWeb == true`: wykonaj `_parseDatabaseInIsolate(mainCsv, thematicCsvs)` bezpośrednio (lub z `await Future<void>.delayed(Duration.zero)` dla płynności animacji loadera CSS),
     - Gdy `kIsWeb == false`: użyj `Isolate.run(...)` dla wielowątkowego parsowania na iOS/Android/macOS.
2. **Szybkie indeksy w pamięci RAM (`QuestionRepository`):**
   - `QuestionModel? getByOfficialQuestionNumber(int officialNumber)` — wyszukiwanie O(1) po oficjalnym numerze pytania Ministerstwa (kolumna 1 `Numer pytania`, np. `891`, `6852`),
   - `List<QuestionModel> searchQuestions({String query, LicenseCategory? category, int? pointsWeight, bool? isBasicPart, String? signCode})` — błyskawiczne wyszukiwanie w < 5 ms po treści w 4 językach, wyjaśnieniu, numerze pytania i kodzie znaku drogowego!
3. Napisz test jednostkowy `test/data/question_repository_web_and_search_test.dart` weryfikujący oba tryby inicjalizacji oraz wyszukiwanie po oficjalnym numerze pytania i kodzie znaku.
```

---

### - [ ] PROMPT 89: System Weryfikacji i Notatek Wykładowcy OSK do Pytań (`OskLecturerNoteOverrideService`)

```text
ZADANIE:
Stwórz w `lib/features/osk_admin/services/osk_lecturer_note_override_service.dart` funkcję pozwalającą wykładowcy lub instruktorowi szkoły jazdy dodać własny komentarz ekspercki (**„👨‍🏫 Wskazówka Wykładowcy Twojego OSK”**) do dowolnego pytania z oficjalnej bazy Ministerstwa.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Dlaczego wykładowcy szkół jazdy będą tym zachwyceni:
   - Każdy doświadczony wykładowca OSK ma swoje ulubione powiedzonka, lokalne przykłady skrzyżowań ze swojego miasta WORD (np. *„Uwaga! Takie samo skrzyżowanie z łamanym pierwszeństwem mamy we Wrocławiu przy ul. Bardzkiej obok WORD-u!”*) i chce, żeby jego kursanci widzieli tę wskazówkę przy pytaniu!
2. Jak działa `OskLecturerNoteOverrideService`:
   - Na ekranie pytania (`question_screen.dart`), w wyszukiwarce pytań oraz w Panelu Administracyjnym OSK instruktor może kliknąć **„➕ Dodaj wskazówkę wykładowcy OSK do tego pytania”** i wpisać notatkę (np. odniesienie do konkretnego skrzyżowania na trasie egzaminacyjnej w ich mieście!).
   - U wszystkich kursantów tej szkoły jazdy nad standardowym wyjaśnieniem pojawia się wyróżniona złotą ramką karta:
     - **`👨‍🏫 Wskazówka Wykładowcy z Twojej Szkoły Jazdy ([Nazwa OSK]):`** wraz z treścią notatki instruktora!
3. Wbuduj od razu zestaw 25 wzorcowych „Wskazówek Eksperta OSK” dla najtrudniejszych pytań egzaminacyjnych.
4. Napisz test jednostkowy i widżetowy `test/features/osk_admin/osk_lecturer_note_override_test.dart`.
```

---

### - [ ] PROMPT 90: Wsparcie dla Polskiego Języka Migowego (PJM) i Trybu Dostępności (`PjmAndAccessibilitySupport`)

```text
ZADANIE:
Wykorzystaj obecne w oficjalnej bazie CSV kolumny `9..12` (*`Nazwa media tłumaczenie migowe (PJM) treść pyt / odp A / B / C`*) i stwórz w `lib/core/accessibility/pjm_and_dyslexia_support.dart` moduł pełnej dostępności dla kursantów niesłyszących (PJM) oraz osób z dysleksją.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Rozszerz `QuestionModel` (`lib/data/models/question_model.dart`) o odczyt kolumn `9..12` z wiersza CSV:
   - `final String? pjmQuestionMedia;`
   - `final String? pjmAnswerAMedia;`
   - `final String? pjmAnswerBMedia;`
   - `final String? pjmAnswerCMedia;`
   - `bool get hasPjmTranslation => pjmQuestionMedia != null && pjmQuestionMedia!.isNotEmpty;`
2. Dodaj w Ustawieniach / Profilu oraz na górnym pasku stanowiska egzaminacyjnego na laptopie przełączniki dostępności:
   - **„🤟 Tryb Polskiego Języka Migowego (PJM)”** — wyświetla przy pytaniach oznaczenie dostępności tłumaczenia PJM oraz panel wideo tłumacza PJM (jak na państwowym egzaminie w WORD dla osób niesłyszących!),
   - **„📖 Tryb Przyjazny Dysleksji i Czytanie Głosowe Pytań (TTS)”** — zwiększa odstępy między literami i wierszami oraz dodaje na ekranie pytania przycisk **„🔊 Przeczytaj pytanie i odpowiedzi na głos”** (korzystający z syntezatora mowy).
3. Napisz test jednostkowy i widżetowy `test/core/pjm_and_accessibility_support_test.dart` sprawdzający parsowanie kolumn PJM z CSV oraz działanie przełączników dostępności.
```

---

### - [ ] PROMPT 91: Zaawansowana Wyszukiwarka Pytań i Przepisów dla Wykładowcy i Kursanta (`question_search_screen.dart`)

```text
ZADANIE:
Rozbuduj ekran wyszukiwarki pytań `lib/features/learning/question_search_screen.dart` w potężne narzędzie dydaktyczne dla kursantów oraz wykładowców prowadzących zajęcia w sali OSK.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Wielokryterialne filtry w `QuestionSearchScreen` (działające natychmiastowo dzięki indeksowi z Promptu 88):
   - **Wyszukiwanie po oficjalnym numerze ID pytania Ministerstwa** (np. wpisanie `#6852` lub `891` znajduje dokładnie to pytanie),
   - **Filtr po kodzie znaku drogowego** (np. wybór `A-7`, `B-20`, `D-40`, `T-6a`, `S-2`, `P-4` pokazuje wszystkie pytania egzaminacyjne WORD z tym znakiem!),
   - **Filtr po wadze punktowej:** `Wszystkie` | `🔥 3 punkty (Wysokie ryzyko)` | `2 punkty` | `1 punkt`,
   - **Filtr po części egzaminu:** `Część podstawowa (TAK/NIE)` | `Część specjalistyczna (A/B/C)`,
   - **Filtr po statusie kursanta:** `Moje błędne odpowiedzi` | `Jeszcze nierozwiązane` | `Ulubione`.
2. **Tryb „Rozwiąż Wyfiltrowany Zestaw na Żywo”:**
   - Przycisk **„▶ Rozpocznij sesję treningową z znalezionych pytań (N pytań)”** — pozwala wykładowcy na sali (lub kursantowi w domu) jednym kliknięciem odpalić quiz np. ze wszystkich 45 pytań za 3 punkty dotyczących znaku `A-7` i skrzyżowań!
3. Napisz test widżetowy `test/features/learning/question_search_advanced_filters_test.dart`.
```

---

### - [ ] PROMPT 92: Kreator Egzaminów Celowanych („Tylko Pytania za 3 Pkt / Wybrane Działy”) (`CustomExamBuilderScreen`)

```text
ZADANIE:
Stwórz w `lib/features/exam/screens/custom_exam_builder_screen.dart` kreator spersonalizowanych egzaminów treningowych dla kursantów i szkół jazdy (**„Kreator Egzaminu Celowanego”**), dostępny z `ExamHubScreen`.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Gotowe Presety Egzaminacyjne 1-Click + Konfigurator Własny:
   - **Preset 1: „💀 Zabójcy Egzaminu WORD – Tylko Pytania za 3 Punkty (25 pytań)”** (na państwowym egzaminie pomyłka w trzech pytaniach za 3 punkty to już 65/74 pkt i oblany egzamin!),
   - **Preset 2: „🔀 Tylko Skrzyżowania, Ronda i Sygnalizacja Świetlna (30 pytań)”**,
   - **Preset 3: „🛑 Wielki Sprawdzian ze Znaków Pionowych i Poziomych (30 pytań)”**,
   - **Preset 4: „⚡ Szybki Sprint Egzaminacyjny (15 pytań w 8 minut)”**,
   - **Tryb Własny:** zaznacz dowolne z 22 działów tematycznych, wybierz liczbę pytań (`10 / 20 / 32 / 50`) oraz czy licznik czasu `20s/15s` ma być włączony czy wyłączony.
2. Po zakończeniu egzaminu celowanego wynik prezentowany jest na `ExamResultsScreen` z pełną analizą błędów, oficjalnymi znakami SVG i podstawami prawnymi.
3. Napisz test widżetowy `test/features/exam/custom_exam_builder_test.dart`.
```

---

### - [ ] PROMPT 93: Algorytm Predykcji Zdania Egzaminu w WORD (`WordPassProbabilityCalculator`)

```text
ZADANIE:
Stwórz w `lib/features/profile/services/word_pass_probability_calculator.dart` oraz widżecie `WordPassProbabilityGaugeCard` matematyczny model predykcyjny wyliczający **Prawdopodobieństwo Zdania Egzaminu Państwowego w WORD za Pierwszym Razem (`0% .. 99%`)**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Formuła matematyczna modelu `WordPassProbabilityCalculator`:
   - Uwzględnia 4 ważone czynniki:
     1. **Stabilność ostatnich 5 pełnych symulacji WORD (`waga 40%`):** ile z ostatnich 5 egzaminów przekroczyło próg `68/74 pkt` i jaka jest średnia punktowa (np. średnia `71.5 / 74 pkt`),
     2. **Opanowanie pytań o wadze 3 punktów (`waga 25%`):** skuteczność procentowa w pytaniach najwyższego ryzyka,
     3. **Pokrycie 22 działów i 15 modułów Kursu OSK (`waga 20%`):** czy kursant nie ma „białych plam” (działów z `0%` przerobionego materiału),
     4. **Wskaźnik wyczyszczenia błędów i Top 100 Pułapek (`waga 15%`)**.
2. Zwraca obiekt `WordPassPredictionReport`:
   - `probabilityPercent` (`0..99`),
   - `readinessLevel` (`Niska – nie zapisuj się jeszcze na WORD`, `Średnia – na granicy 66–68 pkt`, `Wysoka – gotowy na egzamin wewnętrzny`, `🟢 Ekspercka (>92%) – Pewniak na WORD za 1. razem!`),
   - `top3ActionsToBoostScore` — 3 konkretne kroki, które najszybciej podniosą szansę zdania (np. *„+8% szans: popraw 12 błędnych pytań za 3 punkty z działu Pierwszeństwo przejazdu”*).
3. Wyświetl widżet `WordPassProbabilityGaugeCard` na `DashboardScreen`, w `ProfileScreen` oraz w Karcie Kursanta w Panelu Instruktora OSK!
4. Napisz test jednostkowy `test/features/profile/word_pass_probability_calculator_test.dart`.
```

---

### - [ ] PROMPT 94: Tryb „Symulacja Stresu Egzaminacyjnego WORD (Hardcore Exam Mode)” w `ExamHubScreen`

```text
ZADANIE:
Dodaj w `lib/features/exam/exam_hub_screen.dart` oraz `lib/features/exam/services/word_exam_generator.dart` specjalny wariant egzaminu państwowego: **„🔥 Tryb Stresu Egzaminacyjnego WORD (Najtrudniejszy Zestaw 32 Pytań)”**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Jak działa generator w trybie `ExamDifficultyMode.hardcoreWordStress`:
   - Zachowuje w 100% oficjalną strukturę państwową (20 pytań podstawowych za 3/2/1 pkt + 12 specjalistycznych za 3/2/1 pkt, dokładnie 74 pkt max, próg 68/74 pkt),
   - Jednak podczas losowania pytań do każdego slotu punktowego priorytetyzuje:
     1. Pytania, w których kursant w przeszłości popełnił błąd lub odpowiadał w ostatniej sekundzie czasu,
     2. Najtrudniejsze pytania ze zbioru *Top 100 Pułapek Egzaminacyjnych WORD* oraz pytań ze skrzyżowaniami i tramwajami.
   - Zegar tyka z realistycznym ostrzeżeniem wizualnym i dźwiękowym w ostatnich 5 sekundach (z możliwością wyciszenia), a przycisk wcześniejszego podglądu odpowiedzi jest całkowicie zablokowany do 32. pytania.
2. Zdanie tego trybu na `>= 68/74 pkt` przyznaje kursantowi specjalną odznakę **„🛡️ Odporny na Stres WORD (Zdany Najtrudniejszy Zestaw)”**, widoczną również dla instruktora w Panelu OSK.
3. Napisz test jednostkowy i widżetowy `test/features/exam/hardcore_word_stress_exam_test.dart`.
```

---

### - [ ] PROMPT 95: Automatyczny Strażnik Spójności Danych przy Starcie (`DatabaseStartupSelfCheckService`)

```text
ZADANIE:
Stwórz w `lib/core/services/database_startup_self_check_service.dart` serwis autodiagnostyki i samonaprawy stanu aplikacji uruchamiany przy starcie (`main.dart`), chroniący przed jakimikolwiek uszkodzeniami pamięci lokalnej (`SharedPreferences` / `IndexedDB` w przeglądarce).

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Co sprawdza i automatycznie naprawia `DatabaseStartupSelfCheckService.verifyAndHeal(SharedPreferences prefs)`:
   - **Integralność JSON w `SharedPreferences`:** jeśli którykolwiek klucz JSON (historia egzaminów, postęp pytań, postęp kursu OSK, kody voucherów, podgląd zablokowanych działów) zawiera uszkodzony lub niekompletny JSON (np. po nagłym zamknięciu przeglądarki lub rozładowaniu telefonu), serwis bezpiecznie odzyskuje poprawne rekordy zamiast dopuścić do wyjątku `FormatException` przy starcie aplikacji!
   - **Normalizacja indeksów kategorii (`0..4` -> `LicenseCategory.b/a/c/d/t`) i języka (`0..3` -> `PL/EN/DE/UA`):** przywraca bezpieczne wartości domyślne, gdyby indeks wyszedł poza zakres.
   - **Weryfikacja spójności zegara i dat ważności subskrypcji / kodów OSK.**
2. Zwraca lekki raport diagnostyczny `StartupSelfCheckReport` logowany w `AppLogger`.
3. Napisz test jednostkowy `test/core/database_startup_self_check_test.dart` wstrzykujący celowo uszkodzone stringi JSON do `SharedPreferences` i potwierdzający, że aplikacja startuje czysto bez żadnego błędu.
```

---

### - [ ] PROMPT 96: Odchudzenie Paczki Produkcyjnej i Optymalizacja Zasobów (`AssetBundleSizeOptimizer`)

```text
ZADANIE:
Zoptymalizuj konfigurację zasobów w `pubspec.yaml` oraz strukturę katalogu `assets/`, aby produkcyjna aplikacja (`Flutter Web`, `Android .aab`, `iOS .ipa`) nie pakowała nieużywanych przez aplikację w runtime roboczych plików Excela (`.xlsx`), zachowując je bezpiecznie w repozytorium dla skryptów walidacyjnych.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Sprawdź `pubspec.yaml` oraz katalog `assets/`:
   - Przenieś surowe pliki referencyjne `.xlsx` (`DANE.xlsx`, `katalog_pytania_egzminacyjne_kandydat_01072024.xlsx`, `pytaniaNaukaJazdy.xlsx` — łącznie **~3,8 MB** nieużywanych w runtime arkuszy Excela!) z `assets/` do `tool/reference_data/` (aktualizując ścieżkę w skrypcie walidacyjnym z Promptu 79).
   - Upewnij się, że w `pubspec.yaml` w sekcji `flutter: assets:` zadeklarowane są wyłącznie faktycznie używane przez aplikację zasoby (`assets/*.png`, `assets/*.jpg`, `assets/DANE1.csv`, `assets/pogrupowaneBazy/1..22.csv`, `assets/road_signs_pl.json`, `assets/signs_svg/`).
2. Napisz test `test/core/asset_bundle_manifest_test.dart`, który weryfikuje, że wszystkie obrazy, flagi, pliki CSV i JSON zadeklarowane w `pubspec.yaml` istnieją na dysku, a żadne pliki `.xlsx` nie obciążają bundla produkcyjnego.
```

---

### - [ ] PROMPT 97: Kompleksowy Test Strażnika Merytorycznego Wszystkich 3549 Pytań (`test/data/questions_legal_and_linguistic_audit_test.dart`)

```text
ZADANIE:
Stwórz w `test/data/questions_legal_and_linguistic_audit_test.dart` rygorystyczny automatyczny test jednostkowy (Strażnik Jakości Merytorycznej CI/CD), który przy każdym uruchomieniu `flutter test` weryfikuje poprawność wszystkich **3549 pytań egzaminacyjnych**, **22 działów CSV** oraz **359 znaków drogowych**.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
Test musi przejść przez wszystkie 3549 pytań w `QuestionRepository` i rzucić błąd z dokładnym `ID` pytania, gdyby:
1. Którekolwiek pytanie podstawowe (`Tak`/`Nie`) miało wyjaśnienie (`explanation`) zaczynające się od przeciwnego słowa (`Ans == Tak`, a wyjaśnienie zaczyna się od `Nie.` lub `Ans == Nie`, a wyjaśnienie zaczyna się od `Tak.`).
2. Którekolwiek pytanie miało puste lub zbyt krótkie wyjaśnienie (`explanation.trim().length < 25`).
3. Którekolwiek pytanie miało puste tłumaczenie treści pytania w którymkolwiek z 4 języków: **Polskim (`PL`)**, **Angielskim (`EN`)**, **Niemieckim (`DE`)** lub **Ukraińskim (`UA`)**.
4. Którekolwiek pytanie specjalistyczne (`A`/`B`/`C`) miało pustą odpowiedź A, B lub C w językach `PL`, `EN`, `DE`, `UA`.
5. Którekolwiek wyjaśnienie zawierało znane halucynacje prawne (np. limit `140 km/h` przypisany do autobusu; twierdzenie, że znak `B-25` zakazuje wyprzedzania motocykli jednośladowych).
6. Którykolwiek z 359 znaków w `assets/road_signs_pl.json` nie posiadał odpowiadającego mu wektora `.svg` w `assets/signs_svg/` lub miał pustą nazwę w `PL/EN/DE/UA`.
```

---

### - [ ] PROMPT 98: Pełny Audyt UX/UI Zero-Overflow na 5 Rozdzielczościach (`test/e2e/multi_resolution_zero_overflow_test.dart`)

```text
ZADANIE:
Stwórz w `test/e2e/multi_resolution_zero_overflow_test.dart` automatyczny test widżetowy renderujący kluczowe ekrany aplikacji na **5 docelowych rozdzielczościach urządzeń**, aby mieć 100% gwarancji, że na żadnym telefonie, tablecie ani laptopie w szkole jazdy nie wystąpi błąd ucięcia tekstu lub `RenderFlex overflowed`.

SZCZEGÓŁOWE WYMAGANIA TECHNICZNE:
1. Przetestuj następujące 5 profili ekranów (`tester.view.physicalSize` / `devicePixelRatio`):
   1. **Mały telefon (`iPhone SE / kompaktowy Android`):** `375 x 667` (`1.0x`),
   2. **Standardowy smartfon (`iPhone 16 Pro`):** `393 x 852`,
   3. **Tablet pionowo (`iPad`):** `820 x 1180`,
   4. **Laptop w biurze OSK (`HD+ 16:9`):** `1366 x 768`,
   5. **Duży monitor / Rzutnik w sali wykładowej OSK (`Full HD 16:9`):** `1920 x 1080`.
2. Na każdej z 5 rozdzielczości wyrenderuj i sprawdź brak jakichkolwiek wyjątków layoutu (`tester.takeException() == null`) dla ekranów:
   - `DashboardScreen`,
   - `OskCourseRoadmapScreen` („Przepustka do Auta”),
   - `OskLecturePlayerScreen` (Odtwarzacz E-Wykładów),
   - `ExamQuestionScreen` (mobilny oraz `DesktopWordExamStationLayout` 16:9),
   - `RoadSignsHomeScreen` oraz `ClassroomBoardScreen` (Tablica Wykładowcy 16:9),
   - `OskAdminPortalScreen` (Panel Kierownika OSK),
   - `OskB2bLandingPageScreen` (`/dla-szkol-jazdy`),
   - `PaywallScreen`.
```

---

### - [ ] PROMPT 99: Dokumentacja Handlowa i Playbook Sprzedaży B2B dla Właściciela Systemu (`OSK_B2B_SALES_PLAYBOOK.md`)

```text
ZADANIE:
Stwórz w katalogu głównym projektu kompletny podręcznik operacyjno-sprzedażowy `OSK_B2B_SALES_PLAYBOOK.md`, zawierający gotowe materiały do natychmiastowego pozyskiwania Ośrodków Szkolenia Kierowców (OSK) w Polsce.

SZCZEGÓŁOWE WYMAGANIA MERYTORYCZNE:
1. **Strategia Cenowa i Pakiety B2B dla OSK:**
   - Dokładna tabela cennika hurtowego kodów (`9,90 zł / 7,90 zł za kod 90 dni`) vs Abonament Nielimitowany dla Szkoły (`149 zł / mies. do 3 instruktorów`, `249 zł / mies. bez limitu`),
   - Instrukcja rozliczania na start w ramach **Działalności Nierejestrowanej** (wystawianie rachunku/faktury bez VAT w koszty podatkowe OSK) oraz przejścia na JDG.
2. **Skrypt Rozmowy Telefonicznej i Spotkania na Żywo w Biurze OSK (Krok po Kroku – 3 minuty):**
   - Co dokładnie powiedzieć właścicielowi szkoły jazdy w pierwszych 20 sekundach,
   - Jak otworzyć na laptopie `OskSalesProposalGeneratorScreen` (Prompt 70), wydrukować przed spotkaniem spersonalizowany arkusz z 10 darmowymi kodami QR z nazwą jego szkoły i położyć mu na biurku,
   - Gotowe odpowiedzi na 5 najczęstszych obiekcji właścicieli OSK (*„Mamy już ZdamyTo / Grupę Image”*, *„Nie mam czasu zmieniać systemu”*, *„A co na to kontrola ze Starostwa?”*, *„Czy to działa na naszych starych laptopach w sali wykładowej?”*).
3. **3 Gotowe Szablony Wiadomości Cold-Email / SMS / Messenger do Szkół Jazdy.**
4. **Ściągawka wszystkich linków i skrótów w aplikacji** (`/dla-szkol-jazdy`, `/osk-admin`, `/osk/kiosk`, PIN instruktora, generowanie protokołów A4).
```

---

### - [ ] PROMPT 100: 🏆 WIELKI FINAŁ 100/100 — Master Certification & Golden Build (`Web + Android .aab + iOS`)

```text
ZADANIE:
Przeprowadź ostateczną certyfikację całego 100-etapowego planu transformacji aplikacji `Nauka Jazdy – Testy i Wiedza & Platforma OSK`, weryfikując 100% poprawność merytoryczną, funkcjonalną i techniczną na wszystkich 3 platformach (**Web Laptop 16:9**, **Android Google Play**, **iOS App Store**).

SZCZEGÓŁOWE WYMAGANIA WERYFIKACYJNE:
1. **Weryfikacja Tablicy Postępu w `queue.md`:**
   - Sprawdź, że wszystkie prompty `PROMPT 01` .. `PROMPT 99` posiadają odhaczony status `- [x]`.
2. **Weryfikacja Merytoryczna Bazy Pytań i Znaków:**
   - Uruchom `flutter test --no-pub test/data/questions_legal_and_linguistic_audit_test.dart` — potwierdź `0` sprzecznych wyjaśnień, `0` brakujących tłumaczeń `PL/EN/DE/UA` w 3549 pytaniach oraz `100%` kompletność oficjalnych wektorów SVG znaków drogowych 1:1.
3. **Weryfikacja Analizy Statycznej i Pełnego Zestawu Testów:**
   - Uruchom `flutter analyze` — wynik: **`No issues found!`** (`0` błędów, `0` ostrzeżeń).
   - Uruchom cały pakiet testów projektu: `flutter test --no-pub` — **100% wszystkich testów jednostkowych, widżetowych, obciążeniowych i E2E przechodzi na zielono**.
4. **Weryfikacja Złotych Buildów Produkcyjnych (Golden Builds):**
   - `flutter build web --release` (gotowa paczka `build/web/` na laptopy kursantów i biura OSK),
   - `flutter build appbundle --release` (gotowa paczka `build/app/outputs/bundle/release/app-release.aab` do Google Play),
   - `flutter build ios --release --no-codesign` (gotowy build produkcyjny iOS do App Store).
5. Oznacz `PROMPT 100` w `queue.md` jako `- [x]` i wypisz końcowy certyfikat gotowości systemu.
```
