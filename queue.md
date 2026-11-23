# 🚀 QUEUE.MD — Minimalizacja UI/UX, Architektura 3 Sekund i Daylight Precision 2.0
## 30 Ultra-Szczegółowych Promptów dla Modelu Hydrogen (Prompty 01–30)

> **INSTRUKCJA STERUJĄCA DLA AGENTA (TRYB SNAJPERA):**
> 1. Zawsze zaczynaj od przeczytania `docs/CODE_MAP.md` i znajdź pierwszy niezaznaczony prompt `- [ ]` poniżej.
> 2. Realizuj **100% wymagań promptu** — zero skrótów, zero `// TODO`, pełna kompatybilność wsteczna z istniejącymi kluczami `Key(...)` używanymi w testach regresyjnych oraz perfekcyjny wygląd w domyślnym Jasnym Motywie (**Daylight Precision 2026**) i Ciemnym Motywie OLED.
> 3. Po wdrożeniu: uruchom `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze` oraz wskazane testy (`flutter test --no-pub ...`), dopisz zmiany w 1 zwięzłej linijce do `docs/CODE_MAP.md`, odhacz `- [x]` w Tablicy Postępu i nagłówku promptu w `docs/QUEUE.md`, a następnie wykonaj `git add -A && git commit -m "Queue: ukończono zadanie [numer]"`.

---

## 📊 Tablica Postępu — Minimalizacja UI/UX & Daylight Precision 2.0 (Prompty 01–30)

### BLOK U1: Fundamenty Design Systemu „Daylight Precision 2026” i Szybkie Przełączanie Motywu
- [x] **PROMPT 01:** Globalny przełącznik Jasny/Ciemny Motyw 1-Click (`ThemeQuickTogglePill`) w TopBarze Dashboardu i `DesktopSidebar` + utrwalenie domyślnego `ThemeMode.light`
- [x] **PROMPT 02:** Komponent nawigacji segmentowej klasy Apple/Linear (`DaylightSegmentedTabs`) do porządkowania złożonych ekranów bez przewijania
- [x] **PROMPT 03:** Zunifikowany nagłówek ekranów podrzędnych (`DaylightPageHeader`) z okruszkami nawigacji (Breadcrumbs) na desktopie `>= 1024 px` i czystym przyciskiem powrotu na mobile
- [ ] **PROMPT 04:** Globalna Paleta Szybkiego Dostępu `Cmd+K / Ctrl+K` oraz przycisk „Szukaj wszędzie” (`GlobalCommandPaletteDialog`) — błyskawiczny skok do dowolnego znaku, pytania, wykładu lub symulatora w 1 sekundę
- [ ] **PROMPT 05:** Dopracowanie kontrastu i obramowań kart `AppCard`, pigułek statusu i pól wyszukiwania w Jasnym Motywie (`Daylight Surface Hierarchy`) we wszystkich współdzielonych widżetach `lib/shared/widgets/`

### BLOK U2: Radykalna Minimalizacja Ekranu Głównego (`DashboardScreen` & `DesktopBentoDashboard`)
- [ ] **PROMPT 06:** Kompresja 3 banerów OSK na Dashboardzie (`OskSchoolHeaderBanner`, `OskSchoolAnnouncementBanner`, `OskAssignedHomeworkCard`) w 1 inteligentny, rozwijany pasek `CompactOskStatusStrip`
- [ ] **PROMPT 07:** Konsolidacja 3 dublujących się kart gotowości (`_HeroReadinessCard`, `WordPassProbabilityGaugeCard`, `OskDailyStudyPlanCard`) w 1 krystalicznie czystą kartę `UnifiedHeroNextStepCard`
- [ ] **PROMPT 08:** Uporządkowanie głównej siatki akcji na `DashboardScreen` (Mobile) do układu **Bento 2×2** (*Kurs OSK 30h*, *Pytania 22 Działy*, *Egzamin WORD*, *Powtórki i Błędy*) + usunięcie zdublowanej karty `_RandomWordExamCard`
- [ ] **PROMPT 09:** Kompaktowy poziomy pasek 4 narzędzi szybkiego treningu na `DashboardScreen` (`QuickToolsPillRow`: *Fiszki*, *Top 100 Pułapek*, *Szukaj Pytań*, *Plac WORD*) zamiast 4 dużych pionowych banerów
- [ ] **PROMPT 10:** Minimalizacja `DesktopBentoDashboard` (`>= 1024 px`) do czystego układu 16:9 mieszczącego się na jednym ekranie laptopa bez pionowego chaosu

### BLOK U3: Przebudowa Zakładki „Nauka” (`/learn`) w Zintegrowane Centrum Teorii (3 Sub-Zakładki)
- [ ] **PROMPT 11:** Dodanie 3-segmentowego przełącznika na górze zakładki `/learn` (`lib/kategorie.dart`): **[ 1. Działy Pytań (22) | 2. Kurs OSK (22 Wykłady) | 3. Szybki Trening ]**
- [ ] **PROMPT 12:** Pogrupowanie 22 działów tematycznych w `lib/kategorie.dart` w 4 przejrzyste sekcje tematyczne z filtrem pigułkowym (*Wszystkie*, *Znaki i Sygnały*, *Pierwszeństwo i Manewry*, *Pojazd, Ratownictwo i Prawo*) + pasek wyszukiwarki działu
- [ ] **PROMPT 13:** Widok sub-zakładki **„3. Szybki Trening”** wewnątrz `/learn` — czyste karty wejścia do: *Fiszek SM-2*, *Top 100 Pułapek WORD*, *Kliniki Błędów AI*, *Wyszukiwarki Pytań* oraz *Modułów Specjalistycznych Kat. A / C / D / T*
- [ ] **PROMPT 14:** Dopracowanie czytelności `OskCourseRoadmapScreen` w Jasnym Motywie — kompaktowy nagłówek „Przepustki do Auta” i czytelny wskaźnik postępu 22 modułów bez przytłaczających bloków tekstu
- [ ] **PROMPT 15:** Dopracowanie `OskLecturePlayerScreen` w Jasnym Motywie — tryb „Skupienie na Treści” (Focus Mode), wyraźna separacja slajdu od panelu bocznego i czyste tarcze znaków `RoadSignBadge` na białym tle

### BLOK U4: Przebudowa Zakładki „Znaki” (`/knowledge`) — Koniec z Zakopanymi Kategoriami Znaków!
- [ ] **PROMPT 16:** Podział `RoadSignsHomeScreen` (`lib/features/signs/road_signs_home_screen.dart`) za pomocą `DaylightSegmentedTabs` na 3 logiczne widoki: **[ 1. Znaki (418) | 2. Symulatory & Ściąga | 3. Plac WORD & Auto ]**
- [ ] **PROMPT 17:** Widok **[1. Znaki (418)]** w `RoadSignsHomeScreen` — siatka 10 kategorii znaków drogowych widoczna **natychmiast na pierwszym ekranie** pod wyszukiwarką + 2 kompaktowe pigułki akcji u góry (*Quiz na czas*, *25 Par Bliźniaczych*)
- [ ] **PROMPT 18:** Widok **[2. Symulatory & Ściąga]** w `RoadSignsHomeScreen` — uporządkowana siatka 6 interaktywnych narzędzi teoretycznych (*Laboratorium 30 Skrzyżowań 2D*, *Łamane Pierwszeństwo 2D*, *Wykłady o Skrzyżowaniach*, *Fizyka Drogi Hamowania*, *Kalkulator Punktów i Recydywy*, *Ściąga PoRD 2026*, *Trener Pierwszej Pomocy RKO/AED*)
- [ ] **PROMPT 19:** Widok **[3. Plac WORD & Auto]** w `RoadSignsHomeScreen` — uporządkowana siatka narzędzi praktycznych (*Zadanie 1: Pod Maską i Światła*, *Atlas 5 Aut Egzaminacyjnych WORD*, *Symulator Placu 2D: Łuk i 3 Parkowania*, *AI Egzaminator Głosowy*, *Wirtualny Kokpit 32 Kontrolek*, *Dziennik 30h Jazd*)
- [ ] **PROMPT 20:** Dopracowanie `RoadSignsListScreen` i `RoadSignDetailScreen` w Jasnym Motywie — ekspozycja pobranych grafik PNG 1:1 ze `znaki-drogowe.pl` bez zbędnych podwójnych ramek, z szybkim filtrem podkategorii (np. w `Znaki dodatkowe`: *G-1..G-4*, *Urządzenia BRD U-**, *Kierowanie ruchem KP-**)

### BLOK U5: Uporządkowanie Zakładek „Egzamin” (`/exam`), „Powtórki” (`/saved`) oraz „Profil & OSK” (`/profile`)
- [ ] **PROMPT 21:** Minimalizacja `ExamHubScreen` (`lib/features/exam/exam_hub_screen.dart`) — główna karta *Egzamin Państwowy WORD 1:1* na górze, rząd 3 kafelków trybów (*Kreator Własny*, *Tryb Stresu WORD*, *Egzamin Wewnętrzny OSK*) oraz zwijana sekcja 40 arkuszy predefiniowanych
- [ ] **PROMPT 22:** Dopracowanie ekranów pytań `QuestionScreen` i `ExamQuestionScreen` w Jasnym Motywie — maksymalny kontrast treści pytania, ergonomiczne przyciski `TAK / NIE` i `A / B / C` z wyraźnym stanem `hover/selected` oraz czysta karta wyjaśnienia `ExamExplanationCard`
- [ ] **PROMPT 23:** Uporządkowanie `ReviewCenterScreen` (`/saved`) w Jasnym Motywie — jeden wyraźny przycisk CTA *„Rozpocznij inteligentną powtórkę na dziś (X pytań)”* na górze + czyste karty *SM-2*, *Moje Błędy (+ Klinika Błędów AI)*, *Zapisane* i *Wskazówki*
- [ ] **PROMPT 24:** Reorganizacja `ProfileScreen` (`lib/features/profile/presentation/profile_screen.dart`) w 3 czytelne sekcje w stylu iOS 18 / Revolut: **(1) Teczka Kursanta OSK** (*Przepustka do Auta QR*, *Karta Zajęć*, *Grafik Rezerwacji Jazd*, *Przewodnik PKK*, *Kod Vouchera*), **(2) Wygląd, Język i Dostępność**, **(3) Strefa Instruktora i Szkoły OSK** (*Tablica Wykładowcy 16:9*, *Tryb Kiosk*, *Panel Admina OSK*)
- [ ] **PROMPT 25:** Ujednolicenie etykiet i ikon w dolnym pasku `NavigationBar` (Mobile) oraz `DesktopSidebar` (`DesktopAppScaffold`) + skrót do Globalnej Wyszukiwarki `Cmd+K` i przełącznika `☀️/🌙` w panelu bocznym

### BLOK U6: Spójność Jasnego Motywu w Symulatorach, Dostępność WCAG AAA i Certyfikacja E2E
- [ ] **PROMPT 26:** Dopracowanie Jasnego Motywu w symulatorach 2D (`OskInteractiveIntersectionLabScreen`, `BrokenPrioritySimulatorScreen`, `OskManeuveringYardSimulatorScreen`, `OskBrakingDistancePhysicsLabScreen`) — czytelne nagłówki i panele sterowania wokół płótna symulatora
- [ ] **PROMPT 27:** Dopracowanie Jasnego Motywu w Panelu Administracyjnym OSK (`OskAdminPortalScreen`) i Landing Page B2B (`OskB2bLandingPageScreen`) — przełącznik Jasny/Ciemny dla biura OSK i wysoki kontrast tabel kursantów
- [ ] **PROMPT 28:** Audyt i korekta mikro-interakcji, fokusów klawiaturowych (`FocusVisible`) i zaokrągleń (`18px` karty, `14px` przyciski, `12px` chipy) we wszystkich 5 głównych zakładkach
- [ ] **PROMPT 29:** Automatyczny Test Strażnika Architektury UI/UX i Jasnego Motywu (`test/core/theme/daylight_ux_architecture_audit_test.dart`) — weryfikacja domyślnego `ThemeMode.light`, kontrastu WCAG, nawigacji 3-segmentowej w `/learn` i `/knowledge` oraz braku przepełnienia (`RenderFlex overflow`) na mobile `375×812` i desktopie `1440×900`
- [ ] **PROMPT 30:** 🏆 Finałowa Certyfikacja UI/UX Daylight Precision 2.0 — `flutter analyze` (0 błędów), 100% zielonych testów i produkcyjny build `flutter build web --release`

---

## 🛠️ SZCZEGÓŁOWE SPECYFIKACJE PROMPTÓW (01–30)

---

### PROMPT 01: Globalny przełącznik Jasny/Ciemny Motyw 1-Click (`ThemeQuickTogglePill`) w TopBarze Dashboardu i `DesktopSidebar` + utrwalenie domyślnego `ThemeMode.light`
- **Status:** `- [x]`
- **Cel:** Umożliwić użytkownikowi błyskawiczne przełączanie motywu `Jasny (domyślny) ↔ Ciemny OLED` jednym kliknięciem bezpośrednio z górnego paska ekranu głównego (`DashboardScreen`) oraz z bocznego paska desktopowego (`DesktopSidebar`), bez konieczności szukania opcji w Profilu.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/shared/widgets/theme_quick_toggle_pill.dart` (nowy reużywalny widżet)
  - `lib/features/dashboard/dashboard_screen.dart` (dodanie `ThemeQuickTogglePill` w `_DashboardTopBar`)
  - `lib/shared/layout/desktop_app_scaffold.dart` (dodanie `ThemeQuickTogglePill` w dolnej/górnej strefie `DesktopSidebar`)
  - `test/core/theme/theme_quick_toggle_pill_test.dart` (nowy test widżetowy)
- **Wymagania implementacyjne:**
  1. Utwórz `ThemeQuickTogglePill` (`Key('theme_quick_toggle_pill')`) odczytujący `appSettingsProvider` i przełączający między `ThemeMode.light` a `ThemeMode.dark` (gdy aktualnie aktywny jest jasny, kliknięcie włącza `ThemeMode.dark`, i odwrotnie) z lekką wibracją `HapticService.selectionClick()` oraz czytelny tooltipem (`T.t('Przełącz motyw jasny / ciemny')`).
  2. W stanie jasnym pigułka wyświetla ikonę słońca (`Icons.light_mode_rounded` w kolorze `AppColors.warning` na tle `colors.card` z obrysem `colors.border`), a w stanie ciemnym ikonę księżyca (`Icons.dark_mode_rounded` w kolorze `AppColors.secondary`).
  3. Zintegruj `ThemeQuickTogglePill` w `_DashboardTopBar` (obok pigułki serii dni i przycisku PRO) oraz w `DesktopSidebar`.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/core/theme/theme_quick_toggle_pill_test.dart test/core/theme/app_theme_test.dart test/core/providers/app_settings_provider_test.dart`

---

### PROMPT 02: Komponent nawigacji segmentowej klasy Apple/Linear (`DaylightSegmentedTabs`) do porządkowania złożonych ekranów bez przewijania
- **Status:** `- [x]`
- **Cel:** Stworzyć elegancki, wysoko-kontrastowy komponent przełącznika zakładek wewnętrznych (`DaylightSegmentedTabs`), który pozwoli podzielić przeładowane ekrany (`/learn` oraz `/knowledge`) na 3 czyste pod-widoki przełączane w ułamku sekundy.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/shared/widgets/daylight_segmented_tabs.dart` (nowy widżet)
  - `test/shared/widgets/daylight_segmented_tabs_test.dart` (nowy test widżetowy)
- **Wymagania implementacyjne:**
  1. `DaylightSegmentedTabs` przyjmuje listę elementów `List<DaylightTabItem>` (`id`, `label`, `icon`, opcjonalny `badgeText`, `tabKey`), `selectedIndex` oraz `ValueChanged<int> onChanged`.
  2. W Jasnym Motywie kontener tła ma kolor `AppColors.lightSurfaceElevated` (`#F1F5F9`), zaokrąglenie `16px`, wewnętrzny padding `4px` i obramowanie `1px solid AppColors.lightBorder`. Aktywna zakładka ma tło `Colors.white` (`#FFFFFF`), cień `AppColors.lightCardShadows`, pogrubiony tekst `FontWeight.w700` w kolorze `colors.primary` oraz ikonę w kolorze `colors.primary`.
  3. W Ciemnym Motywie tło kontenera to `AppColors.darkSurfaceElevated`, a aktywna zakładka ma tło `AppColors.darkCard` z obrysem `colors.primary.withValues(alpha: 0.45)`.
  4. Obsłuż pełną dostępność (`Semantics(selected: isSelected, button: true)`), stany `hover` myszką oraz płynną animację przejścia respektującą `MediaQuery.disableAnimationsOf(context)`.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/shared/widgets/daylight_segmented_tabs_test.dart`

---

### PROMPT 03: Zunifikowany nagłówek ekranów podrzędnych (`DaylightPageHeader`) z okruszkami nawigacji (Breadcrumbs) na desktopie `>= 1024 px` i czystym przyciskiem powrotu na mobile
- **Status:** `- [x]`
- **Cel:** Zapewnić kursantowi 100% orientacji „gdzie jestem i jak stąd wrócić” na każdym ekranie podrzędnym (symulatory, szczegóły znaku, fiszki, pułapki, kompendium).
- **Pliki do modyfikacji / utworzenia:**
  - `lib/shared/widgets/daylight_page_header.dart` (nowy widżet + `DaylightBreadcrumbItem`)
  - `lib/shared/widgets/app_header.dart` (wzbogacenie o opcjonalne okruszki `breadcrumbs` i spójny wygląd w Jasnym Motywie z zachowaniem 100% kompatybilności wstecznej API)
  - `test/shared/widgets/daylight_page_header_test.dart` (nowy test)
- **Wymagania implementacyjne:**
  1. `DaylightPageHeader` wyświetla czytelny przycisk powrotu (`Key('daylight_header_back_btn')`), tytuł sekcji, opcjonalny podtytuł lub pigułkę statusu oraz na ekranach `>= 768 px` klikalną ścieżkę okruszków (np. `Znaki i Praktyka  ›  Znaki zakazu  ›  B-20 STOP`).
  2. W Jasnym Motywie pasek nagłówka ma czyste tło `colors.card` lub `colors.background` z dolną linią separującą `1px solid colors.border` i wyraźnymi stanami `hover` na przyciskach.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/shared/widgets/daylight_page_header_test.dart`

---

### PROMPT 04: Globalna Paleta Szybkiego Dostępu `Cmd+K / Ctrl+K` oraz przycisk „Szukaj wszędzie” (`GlobalCommandPaletteDialog`) — błyskawiczny skok do dowolnego znaku, pytania, wykładu lub symulatora w 1 sekundę
- **Status:** `- [ ]`
- **Cel:** Zamiast zmuszać użytkownika do pamiętania, w której zakładce jest „RKO/AED”, „Łuk na placu”, „Znak B-36”, „Moduł 10” czy „Kalkulator punktów”, dodać wzorowaną na **Linear / Spotlight / Notion** globalną wyszukiwarkę `GlobalCommandPaletteDialog` otwieraną jednym kliknięciem lupki w TopBarze/Sidebarze lub skrótem `Cmd+K` / `Ctrl+K`.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/core/navigation/global_command_palette_dialog.dart` (nowy serwis indeksujący i modal)
  - `test/core/navigation/global_command_palette_test.dart` (nowy test widżetowy)
- **Wymagania implementacyjne:**
  1. `GlobalCommandPaletteDialog.show(BuildContext context)` otwiera wycentrowany modal w stylu Linear/Spotlight (`Key('global_command_palette_modal')`) z natychmiastowym fokusem w polu `TextField` (`Key('global_command_palette_input')`).
  2. Wyszukiwarka w czasie rzeczywistym przeszukuje 4 grupy zasobów:
     - **Funkcje i Symulatory (25+ pozycji):** np. „Egzamin WORD”, „Symulator Placu / Łuk”, „Pierwsza Pomoc RKO AED”, „Kontrolki”, „Kalkulator Mandatów”, „Fiszki”, „Top 100 Pułapek”, „Przepustka do Auta QR”, „Przewodnik PKK”, „Tablica Wykładowcy 16:9”.
     - **Znaki Drogowe (418 znaków z `RoadSignRepository`):** wyszukiwanie po kodzie (`B-20`, `A-7`, `D-40`, `U-1a`) i nazwie z miniaturą `RoadSignBadge(size: 36, showCodeLabel: false)`.
     - **Wykłady Kursu OSK (22 Moduły z `OskCourseCurriculumCatalog`):** wyszukiwanie po tytule modułu i słowach kluczowych.
     - **Szybki skok do Wyszukiwarki Pytań (`/learn/search`):** gdy użytkownik wpisze numer ID pytania lub frazę pytania.
  3. Gdy pole jest puste, wyświetl 6 najpopularniejszych skrótów („Polecane skróty”). Obsłuż nawigację strzałkami `↑/↓` i zatwierdzanie klawiszem `Enter` oraz `Esc`.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/core/navigation/global_command_palette_test.dart`

---

### PROMPT 05: Dopracowanie kontrastu i obramowań kart `AppCard`, pigułek statusu i pól wyszukiwania w Jasnym Motywie (`Daylight Surface Hierarchy`) we wszystkich współdzielonych widżetach `lib/shared/widgets/`
- **Status:** `- [ ]`
- **Cel:** Upewnić się, że wszystkie współdzielone komponenty w `lib/shared/widgets/` (`AppCard`, `ProgressBar`, `ExplanationCard`, `PrimaryButton`) prezentują się perfekcyjnie w domyślnym Jasnym Motywie.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/shared/widgets/explanation_card.dart`
  - `lib/shared/widgets/progress_bar.dart`
  - `lib/shared/widgets/primary_button.dart`
  - `test/shared/widgets/explanation_card_test.dart`
- **Wymagania implementacyjne:**
  1. W `ExplanationCard` (karta wyjaśnienia odpowiedzi po pytaniu): w Jasnym Motywie zastosuj czyste, wysoko-kontrastowe tło `#FFFFFF` z wyraźnym lewym lub górnym akcentem kolorystycznym (`AppColors.success` / `AppColors.error`), miękkim cieniem `AppColors.lightCardShadows` oraz wyraźnymi pigułkami podstawy prawnej (`#EFF6FF` z tekstem `#1D4ED8`).
  2. W `ProgressBar`: w Jasnym Motywie tło niezapełnionego paska musi mieć wyraźny odcień `#E2E8F0` (`AppColors.lightBorder`), aby postęp `0%..100%` był natychmiast widoczny na białych kartach `#FFFFFF`.
  3. Zachowaj 100% kompatybilności istniejących testów w `test/shared/widgets/explanation_card_test.dart`.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/shared/widgets/explanation_card_test.dart`

---

### PROMPT 06: Kompresja 3 banerów OSK na Dashboardzie (`OskSchoolHeaderBanner`, `OskSchoolAnnouncementBanner`, `OskAssignedHomeworkCard`) w 1 inteligentny, rozwijany pasek `CompactOskStatusStrip`
- **Status:** `- [ ]`
- **Cel:** Zlikwidować „ścianę banerów” na samej górze `DashboardScreen`, która spycha główną kartę nauki w dół ekranu, łącząc informacje ze szkoły jazdy w jeden kompaktowy, elegancki pasek (1 linia w stanie domyślnym, rozwijana po kliknięciu).
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/osk/widgets/compact_osk_status_strip.dart` (nowy widżet łączący branding szkoły, komunikaty i zadane prace domowe)
  - `lib/features/dashboard/dashboard_screen.dart`
  - `test/features/osk/compact_osk_status_strip_test.dart` (nowy test)
- **Wymagania implementacyjne:**
  1. `CompactOskStatusStrip` prezentuje w jednym zgrabnym pasku (`padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10)`):
     - Nazwę/logo szkoły OSK (z `OskSchoolHeaderBanner`),
     - Licznik aktywnych komunikatów lub zadań domowych od instruktora w formie czytelnej pigułki badge (np. `1 zadanie • 1 komunikat`),
     - Przycisk rozwijania (`Rozwiń / Zwiń`) lub otwarcia szczegółów, który po rozwinięciu renderuje pełne widżety `OskSchoolHeaderBanner`, `OskSchoolAnnouncementBanner` i `OskAssignedHomeworkCard` (dzięki czemu wszystkie ich klucze testowe i akcje pozostają w 100% dostępne!).
  2. Jeżeli pojawia się pilne zadanie domowe od instruktora lub komunikat alarmowy, pasek wyświetla wyraźny puls/akcent i pozwala jednym kliknięciem rozpocząć zadanie.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/osk/compact_osk_status_strip_test.dart test/features/osk/osk_school_branding_test.dart test/features/osk/osk_school_announcements_test.dart test/features/osk/osk_instructor_assignments_test.dart`

---

### PROMPT 07: Konsolidacja 3 dublujących się kart gotowości (`_HeroReadinessCard`, `WordPassProbabilityGaugeCard`, `OskDailyStudyPlanCard`) w 1 krystalicznie czystą kartę `UnifiedHeroNextStepCard`
- **Status:** `- [ ]`
- **Cel:** Zastąpić na ekranie głównym `DashboardScreen` trzy duże, powtarzające się karty postępu i predykcji jedną, perfekcyjnie zaprojektowaną kartą główną **„Twój Następny Krok & Gotowość WORD”**, tak aby użytkownik od razu po otwarciu aplikacji widział swój wynik gotowości i **jeden główny przycisk kontynuacji nauki**.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/dashboard/dashboard_screen.dart`
  - `test/features/dashboard/unified_hero_dashboard_test.dart` (nowy test)
- **Wymagania implementacyjne:**
  1. W `DashboardScreen` połącz metrykę szansy zdania WORD, pasek dziennego celu/serii oraz rekomendowany następny krok w sekcji Hero, a szczegółowy raport `WordPassProbabilityGaugeCard` i rozbudowany 3-punktowy `OskDailyStudyPlanCard` umieść w rozwijanym panelu *„Szczegóły analizy AI i plan dnia (3 kroki)”* (`Key('dashboard_expand_ai_plan_toggle')`) — lub w 2 kompaktowych zakładkach wewnątrz karty Hero, zachowując obecność kluczy widżetowych dla testów regresyjnych.
  2. Dodaj w `_DashboardTopBar` przycisk lupki (`Key('dashboard_global_search_button')`) otwierający `GlobalCommandPaletteDialog.show(context)`.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/dashboard/unified_hero_dashboard_test.dart test/features/profile/word_pass_probability_calculator_test.dart test/features/osk/osk_ai_adaptive_study_planner_test.dart`

---

### PROMPT 08: Uporządkowanie głównej siatki akcji na `DashboardScreen` (Mobile) do układu **Bento 2×2** (*Kurs OSK 30h*, *Pytania 22 Działy*, *Egzamin WORD*, *Powtórki i Błędy*) + usunięcie zdublowanej karty `_RandomWordExamCard`
- **Status:** `- [ ]`
- **Cel:** Sprawić, aby pod kartą Hero na telefonie znajdowała się krystalicznie czytelna siatka **4 głównych filarów aplikacji (Bento 2×2)**, bez dublowania kart egzaminacyjnych.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/dashboard/dashboard_screen.dart`
  - `test/features/dashboard/mobile_dashboard_bento_clarity_test.dart` (nowy test)
- **Wymagania implementacyjne:**
  1. Siatka Bento 2×2 na `DashboardScreen` prezentuje 4 równorzędne, czysto zaprojektowane karty w Jasnym Motywie:
     - **Kafelek 1:** `Nauka działami` (`X / Y pytań` + pasek postępu -> `/learn`),
     - **Kafelek 2:** `Symulacja Egzaminu` (`Zdanych: X/Y` + ostatni wynik `/ 74 pkt` -> `/exam`),
     - **Kafelek 3:** `Powtórka Błędów i Zapisane` (`X do powtórki` -> `/learn/saved`),
     - **Kafelek 4:** `Znaki Drogowe i Przepisy` (`418 znaków 1:1` -> `/knowledge`).
  2. Nad lub pod siatką Bento 2×2 znajduje się czysta, kompaktowa karta `Twój Kurs OSK – Przepustka do Auta` (`MobileOskCourseBanner`) ze zintegrowanym wewnątrz niej przyciskiem `dashboard_osk_voucher_button` (*„Kod OSK”*), eliminując wiszący luźno pod kartą `TextButton`.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/dashboard/mobile_dashboard_bento_clarity_test.dart`

---

### PROMPT 09: Kompaktowy poziomy pasek 4 narzędzi szybkiego treningu na `DashboardScreen` (`QuickToolsPillRow`: *Fiszki*, *Top 100 Pułapek*, *Szukaj Pytań*, *Plac WORD*) zamiast 4 dużych pionowych banerów
- **Status:** `- [ ]`
- **Cel:** Zastąpić 4 duże, pełnoszerokościowe karty na dole `DashboardScreen` (`_RandomWordExamCard`, `_ExamTrapsEntryCard`, `_QuestionSearchEntryCard`, `_FlashcardsEntryCard`), które wydłużały ekran o kolejne 500 px, kompaktową siatką 2×2 lub poziomym paskiem mini-kart **„Szybkie Narzędzia”**.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/dashboard/dashboard_screen.dart`
  - `test/features/dashboard/dashboard_quick_tools_grid_test.dart` (nowy test)
- **Wymagania implementacyjne:**
  1. Zgrupuj 4 szybkie narzędzia w sekcji **„Szybki Trening i Narzędzia”** jako zgrabną siatkę 2×2 kompaktowych kafelków (`wysokość ~74 px` zamiast 130 px pełnych banerów):
     - **Top 100 Pułapek WORD** (zachowaj tytuł `Top 100 Pułapek Egzaminacyjnych` i obsługę `openTraps`),
     - **Szybkie Fiszki** (zachowaj tytuł `Szybkie Fiszki Egzaminacyjne` i przejście do `/learn/flashcards`),
     - **Wyszukiwarka Pytań** (zachowaj tytuł `Wyszukiwarka Pytań` i przejście do `/learn/search`),
     - **Losowy Egzamin WORD 1-Click** (szybki start arkusza 32 pytań `_startRandomWordExam`).
  2. Dzięki temu wysokość całego mobilnego Dashboardu spadnie o ponad **45%**, a wszystkie 4 narzędzia zmieszczą się obok siebie na jednym widoku.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/dashboard/dashboard_quick_tools_grid_test.dart`

---

### PROMPT 10: Minimalizacja `DesktopBentoDashboard` (`>= 1024 px`) do czystego układu 16:9 mieszczącego się na jednym ekranie laptopa bez pionowego chaosu
- **Status:** `- [ ]`
- **Cel:** Dopracować wersję laptopową `DesktopBentoDashboard` (`lib/features/dashboard/widgets/desktop_bento_dashboard.dart`) w Jasnym Motywie tak, aby była wzorem ergonomii B2B/OSK (jak Linear i Stripe Dashboard).
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/dashboard/widgets/desktop_bento_dashboard.dart`
  - `test/features/dashboard/desktop_dashboard_bento_test.dart`
- **Wymagania implementacyjne:**
  1. W `DesktopBentoDashboard` zaktualizuj odznakę liczby znaków na `'418 znaków'` lub kompatybilną z testami oraz zastosuj czyste białe karty `#FFFFFF` z cieniem `AppColors.lightCardShadows` w Jasnym Motywie.
  2. Zintegruj karty analityczne (`wordPassProbabilityCard` i `dailyStudyPlanCard`) w jednym wierszu 2-kolumnowym (`Row` 50% / 50%) zamiast ustawiać je jako dwa pełnoszerokościowe bloki jeden pod drugim, oszczędzając 220 px wysokości pionowej na ekranach laptopów `1366×768` i `1920×1080`.
  3. Upewnij się, że wszystkie istniejące testy w `test/features/dashboard/desktop_dashboard_bento_test.dart` przechodzą w 100%.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/dashboard/desktop_dashboard_bento_test.dart`

---

### PROMPT 11: Dodanie 3-segmentowego przełącznika na górze zakładki `/learn` (`lib/kategorie.dart`): **[ 1. Działy Pytań (22) | 2. Kurs OSK (22 Wykłady) | 3. Szybki Trening ]**
- **Status:** `- [ ]`
- **Cel:** Zgromadzić całą naukę teorii w jednej zakładce **„Nauka” (`/learn`)**, tak aby użytkownik klikający „Nauka” miał u samej góry ekranu błyskawiczny wybór: czy chce rozwiązywać pytania z 22 działów, oglądać 22 moduły e-wykładów OSK, czy włączyć szybki trening (Fiszki, Pułapki, Klinika Błędów, Moduły A/C/D/T).
- **Pliki do modyfikacji / utworzenia:**
  - `lib/kategorie.dart`
  - `test/features/learning/learn_hub_segmented_tabs_test.dart` (nowy test)
- **Wymagania implementacyjne:**
  1. Na górze ekranu `Kategorie` (`lib/kategorie.dart`) dodaj `DaylightSegmentedTabs` (`Key('learn_hub_segmented_tabs')`) z 3 segmentami:
     - **Segment 0 (domyślny):** `Działy Pytań (22)` (`Key('learn_tab_categories')`) — wyświetla listę 22 działów tematycznych (zachowując 100% kompatybilności ze wszystkimi istniejącymi testami `Kategorie`!).
     - **Segment 1:** `Kurs OSK (30h)` (`Key('learn_tab_osk_course')`) — osadza lub otwiera podgląd 22 modułów wykładowych `OskCourseRoadmapScreen` bezpośrednio w zakładce Nauka.
     - **Segment 2:** `Szybki Trening` (`Key('learn_tab_quick_training')`) — wyświetla hub szybkich narzędzi treningowych (szczegółowo rozbudowany w Prompcie 13).
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/learning/learn_hub_segmented_tabs_test.dart`

---

### PROMPT 12: Pogrupowanie 22 działów tematycznych w `lib/kategorie.dart` w 4 przejrzyste sekcje tematyczne z filtrem pigułkowym (*Wszystkie*, *Znaki i Sygnały*, *Pierwszeństwo i Manewry*, *Pojazd, Ratownictwo i Prawo*) + pasek wyszukiwarki działu
- **Status:** `- [ ]`
- **Cel:** Ułatwić nawigację po długiej liście 22 działów pytań w `lib/kategorie.dart` poprzez dodanie paska szybkiego filtrowania na 4 logiczne grupy oraz pola wyszukiwania nazwy działu.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/kategorie.dart`
  - `test/features/learning/thematic_categories_grouping_test.dart` (nowy test)
- **Wymagania implementacyjne:**
  1. Nad listą 22 działów w `Segment 0 (Działy Pytań)` dodaj poziomy pasek 4 pigułek filtrujących (`Key('learn_category_group_filter_all')`, `Key('learn_category_group_filter_signs')`, `Key('learn_category_group_filter_traffic')`, `Key('learn_category_group_filter_vehicle_law')`):
     - `Wszystkie (22)` (domyślny — renderuje wszystkie 22 działy),
     - `Znaki i Sygnały (Działy 1–7)`,
     - `Pierwszeństwo i Manewry (Działy 8–15)`,
     - `Pojazd, Ratownictwo i Prawo (Działy 16–22)`.
  2. Każdy kafelek działu w Jasnym Motywie prezentuje czysty numer działu (`01..22`), czytelny tytuł, pasek postępu `opracowano X / Y pytań` oraz procent poprawnych odpowiedzi.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/learning/thematic_categories_grouping_test.dart`

---

### PROMPT 13: Widok sub-zakładki **„3. Szybki Trening”** wewnątrz `/learn` — czyste karty wejścia do: *Fiszek SM-2*, *Top 100 Pułapek WORD*, *Kliniki Błędów AI*, *Wyszukiwarki Pytań* oraz *Modułów Specjalistycznych Kat. A / C / D / T*
- **Status:** `- [ ]`
- **Cel:** Zgromadzić wszystkie rozproszone dotychczas narzędzia aktywnej nauki teorii w jednym miejscu (`Segment 2: Szybki Trening` w zakładce `/learn`), aby kursant zawsze wiedział, gdzie znaleźć Fiszki, Pułapki, Klinikę Błędów i Moduły Specjalistyczne.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/learning/widgets/quick_training_hub_view.dart` (nowy widżet)
  - `lib/kategorie.dart`
  - `test/features/learning/quick_training_hub_view_test.dart` (nowy test)
- **Wymagania implementacyjne:**
  1. `QuickTrainingHubView` prezentuje w czystym układzie 2 sekcje:
     - **Sekcja A: Intensywny Trening Egzaminacyjny (4 karty):**
       1. *Szybkie Fiszki Egzaminacyjne PoRD 2026* (`/learn/flashcards`),
       2. *Top 100 Pułapek Egzaminacyjnych WORD* (`/learn/traps`),
       3. *Klinika Błędów AI — Terapia Naprawcza 3 min* (`/osk/mistake-clinic`),
       4. *Zaawansowana Wyszukiwarka 3 549 Pytań* (`/learn/search`).
     - **Sekcja B: Moduły Specjalistyczne Kategorii i Obcokrajowców (4 karty):**
       1. *Moduł Motocyklowy Kat. A / A1 / A2 / AM* (`/osk/motorcycle`),
       2. *Moduł Zawodowy Kat. C / C+E / D (Tachograf & Ładunki)* (`/osk/truck-bus`),
       3. *Moduł Przyczep i Ciągników Kat. T / B+E* (`/osk/tractor-trailer`),
       4. *Słownik Pojęć i Tryb Dwujęzyczny PL ↔ UA/EN/DE* (`/osk/glossary`).
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/learning/quick_training_hub_view_test.dart`

---

### PROMPT 14: Dopracowanie czytelności `OskCourseRoadmapScreen` w Jasnym Motywie — kompaktowy nagłówek „Przepustki do Auta” i czytelny wskaźnik postępu 22 modułów bez przytłaczających bloków tekstu
- **Status:** `- [ ]`
- **Cel:** Odchudzić wizualnie ekran `OskCourseRoadmapScreen` (`lib/features/osk/presentation/osk_course_roadmap_screen.dart`), usuwając z niego nadmiarowe boksy promocyjne i eksponując 4 bloki 22 modułów e-wykładów w czystym Jasnym Motywie.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/osk/presentation/osk_course_roadmap_screen.dart`
  - `test/features/osk/osk_course_roadmap_screen_test.dart`
- **Wymagania implementacyjne:**
  1. W `OskCourseRoadmapScreen` zastosuj tokeny Jasnego Motywu (`colors.card`, `colors.border`, `AppColors.lightCardShadows`) dla kart 4 bloków wykładowych (`_RoadmapBlockSpec`) oraz poszczególnych 22 modułów.
  2. Zgrupuj drugorzędne narzędzia pomocnicze na dole ekranu w jedną zwijaną lub kompaktową sekcję *„Narzędzia Kursu i Dokumenty OSK”* (*Przepustka QR*, *Karta Zajęć*, *Grafik Jazd*, *Przewodnik PKK*), zachowując wszystkie istniejące klucze `Key(...)` wymagane przez testy w `test/features/osk/osk_course_roadmap_screen_test.dart`.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/osk/osk_course_roadmap_screen_test.dart`

---

### PROMPT 15: Dopracowanie `OskLecturePlayerScreen` w Jasnym Motywie — tryb „Skupienie na Treści” (Focus Mode), wyraźna separacja slajdu od panelu bocznego i czyste tarcze znaków `RoadSignBadge` na białym tle
- **Status:** `- [ ]`
- **Cel:** Dopracować odtwarzacz e-wykładów `OskLecturePlayerScreen` (`lib/features/osk/presentation/osk_lecture_player_screen.dart`) w Jasnym Motywie na wzór **Brilliant.org / Apple Books**, dodając przełącznik **Trybu Skupienia (Focus Mode)** ukrywający boczny spis slajdów na życzenie kursanta.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/osk/presentation/osk_lecture_player_screen.dart`
  - `test/features/osk/osk_lecture_player_v2_test.dart`
- **Wymagania implementacyjne:**
  1. Dodaj w górnym pasku `OskLecturePlayerScreen` przycisk `Key('osk_lecture_focus_mode_toggle')` (*„Tryb skupienia”*), który na ekranach szerokich pozwala schować/pokazać boczną kolumnę spisu slajdów, powiększając kartę slajdu, diagram `OskSlideVisualDiagram` i tabelę porównawczą.
  2. W Jasnym Motywie główne płótno slajdu ma czystą biel `#FFFFFF`, cień `AppColors.lightCardShadows`, a pigułki `Podstawa prawna`, `Mnemotechnika` i `Przykład WORD` mają subtelne, pastelowe tła (`#EFF6FF`, `#FFFBEB`, `#ECFDF5`) z ciemnym, łatwym do czytania tekstem `#0F172A`.
  3. Zachowaj 100% kompatybilności z testami `osk_lecture_player_screen_test.dart` i `osk_lecture_player_v2_test.dart`.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/osk/osk_lecture_player_screen_test.dart test/features/osk/osk_lecture_player_v2_test.dart`

---

### PROMPT 16: Podział `RoadSignsHomeScreen` (`lib/features/signs/road_signs_home_screen.dart`) za pomocą `DaylightSegmentedTabs` na 3 logiczne widoki: **[ 1. Znaki (418) | 2. Symulatory & Ściąga | 3. Plac WORD & Auto ]**
- **Status:** `- [ ]`
- **Cel:** Rozwiązać największy problem użyteczności w zakładce **„Znaki” (`/knowledge`)**: wydzielić 8 kart niezwiązanych bezpośrednio z katalogiem znaków do osobnych sub-zakładek `Symulatory & Ściąga` oraz `Plac WORD & Auto`, aby po kliknięciu „Znaki” użytkownik **od razu widział katalog 10 kategorii znaków drogowych**!
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/signs/road_signs_home_screen.dart`
  - `test/features/signs/road_signs_home_segmented_ux_test.dart` (nowy test)
- **Wymagania implementacyjne:**
  1. Pod polem wyszukiwarki `Key('signs_global_search_field')` w `RoadSignsHomeScreen` dodaj `DaylightSegmentedTabs` (`Key('knowledge_hub_segmented_tabs')`) z 3 zakładkami:
     - **Tab 0 (domyślny):** `Znaki (418)` (`Key('knowledge_tab_signs')`),
     - **Tab 1:** `Symulatory & Ściąga` (`Key('knowledge_tab_simulators')`),
     - **Tab 2:** `Plac WORD & Auto` (`Key('knowledge_tab_practical')`).
  2. Gdy użytkownik wpisze frazę w `signs_global_search_field`, wyszukiwarka natychmiast pokazuje listę pasujących znaków niezależnie od aktywnej sub-zakładki.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/signs/road_signs_home_segmented_ux_test.dart test/features/signs/road_signs_test.dart`

---

### PROMPT 17: Widok **[1. Znaki (418)]** w `RoadSignsHomeScreen` — siatka 10 kategorii znaków drogowych widoczna **natychmiast na pierwszym ekranie** pod wyszukiwarką + 2 kompaktowe pigułki akcji u góry (*Quiz na czas*, *25 Par Bliźniaczych*)
- **Status:** `- [ ]`
- **Cel:** Sprawić, aby w zakładce **[1. Znaki (418)]** siatka 10 kategorii znaków drogowych była na pierwszym planie bez przewijania, a trening znakowy (*Quiz ze znaków*, *Bliźniacze Znaki 25 Par*, *Tablica Wykładowcy 16:9*) był dostępny jako zgrabny rząd kompaktowych kart nad siatką.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/signs/road_signs_home_screen.dart`
  - `test/features/signs/road_signs_home_segmented_ux_test.dart`
- **Wymagania implementacyjne:**
  1. W `Tab 0: Znaki (418)` wyświetl:
     - Kompaktową kartę/wiersz treningu znaków zawierający `Quiz ze znaków drogowych` (zachowaj tekst `'Quiz ze znaków drogowych'`), przycisk `Key('knowledge_twin_signs_button')` (*Bliźniacze Znaki WORD — 25 Par*) oraz przycisk `Key('knowledge_classroom_board_button')` (*Tablica Wykładowcy 16:9*).
     - Bezpośrednio pod nim **Siatkę 10 Oficjalnych Kategorii Znaków Drogowych** (2 kolumny na mobile, 3–5 kolumn na tabletach/desktopie) z autentycznymi podglądami znaków PNG 1:1 ze `znaki-drogowe.pl` i licznikiem znaków w każdej kategorii.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/signs/road_signs_home_segmented_ux_test.dart test/features/signs/road_signs_test.dart test/widget/road_signs_screen_test.dart`

---

### PROMPT 18: Widok **[2. Symulatory & Ściąga]** w `RoadSignsHomeScreen` — uporządkowana siatka 6 interaktywnych narzędzi teoretycznych (*Laboratorium 30 Skrzyżowań 2D*, *Łamane Pierwszeństwo 2D*, *Wykłady o Skrzyżowaniach*, *Fizyka Drogi Hamowania*, *Kalkulator Punktów i Recydywy*, *Ściąga PoRD 2026*, *Trener Pierwszej Pomocy RKO/AED*)
- **Status:** `- [ ]`
- **Cel:** Zgromadzić wszystkie interaktywne symulatory przepisów, fizyki jazdy i kompendium w `Tab 1: Symulatory & Ściąga` w zakładce `/knowledge`.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/signs/road_signs_home_screen.dart`
  - `test/features/signs/knowledge_simulators_tab_test.dart` (nowy test)
- **Wymagania implementacyjne:**
  1. W `Tab 1: Symulatory & Ściąga` zaprezentuj czystą, pogrupowaną listę/siatkę wszystkich symulatorów teoretycznych z bezpośrednimi przejściami:
     - **Skrzyżowania i Pierwszeństwo:**
       1. *Laboratorium 30 Skrzyżowań WORD 2D* (`Key('knowledge_intersection_lab_30_button')` -> `/osk/intersection-lab`),
       2. *Symulator Łamanego Pierwszeństwa 2D* (`Key('knowledge_broken_priority_simulator_button')`),
       3. *Wykłady o Skrzyżowaniach i Pierwszeństwie (8 schematów)* (`Key('knowledge_intersections_button')`).
     - **Przepisy, Fizyka i Ratownictwo:**
       4. *Ściąga WORD: Liczby, Limity Prędkości i Przepisy 2026* (`Key('knowledge_cheatsheet_button')` -> `/knowledge/cheatsheet`),
       5. *Symulator Fizyki Drogi Hamowania i Zatrzymania* (`Key('knowledge_braking_lab_button')` -> `/osk/braking-lab`),
       6. *Kalkulator Punktów Karnych, Mandatów i Recydywy 2026* (`Key('knowledge_penalty_simulator_button')` -> `/compendium/penalty-simulator`),
       7. *Interaktywny Trener Pierwszej Pomocy (Metronom RKO 30:2 & AED)* (`Key('knowledge_first_aid_trainer_button')` -> `/osk/first-aid`).
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/signs/knowledge_simulators_tab_test.dart`

---

### PROMPT 19: Widok **[3. Plac WORD & Auto]** w `RoadSignsHomeScreen` — uporządkowana siatka narzędzi praktycznych (*Zadanie 1: Pod Maską i Światła*, *Atlas 5 Aut Egzaminacyjnych WORD*, *Symulator Placu 2D: Łuk i 3 Parkowania*, *AI Egzaminator Głosowy*, *Wirtualny Kokpit 32 Kontrolek*, *Dziennik 30h Jazd*)
- **Status:** `- [ ]`
- **Cel:** Zgromadzić wszystkie symulatory egzaminu praktycznego na placu manewrowym WORD i obsługi pojazdu w `Tab 2: Plac WORD & Auto` w zakładce `/knowledge`.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/signs/road_signs_home_screen.dart`
  - `test/features/signs/knowledge_practical_tab_test.dart` (nowy test)
- **Wymagania implementacyjne:**
  1. W `Tab 2: Plac WORD & Auto` zaprezentuj wszystkie 6 modułów praktycznych w przejrzystych kartach Jasnego Motywu:
     1. *Egzamin Praktyczny WORD — Pod Maską i Światła* (`Key('knowledge_practical_button')` -> `/knowledge/practical`),
     2. *Symulator Placu Manewrowego 2D (Łuk, Górka i 3 Parkowania)* (`Key('knowledge_yard_simulator_button')` -> `/osk/yard-simulator`),
     3. *AI Egzaminator Głosowy na Placu Manewrowym (5 min)* (`Key('knowledge_voice_examiner_button')` -> `/osk/voice-examiner`),
     4. *Atlas 5 Samochodów Egzaminacyjnych WORD w Polsce* (`Key('knowledge_word_cars_button')` -> `/osk/word-cars`),
     5. *Wirtualny Kokpit WORD — Symulator 32 Kontrolek + Quiz* (`Key('knowledge_lights_button')` oraz `Key('knowledge_cockpit_32_lights_button')` -> `/osk/dashboard-lights` / `/knowledge/lights`),
     6. *Dziennik 30 Godzin Jazd Praktycznych i 20 Zadań WORD* (`Key('knowledge_lessons_tracker_button')` -> `/knowledge/lessons`).
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/signs/knowledge_practical_tab_test.dart`

---

### PROMPT 20: Dopracowanie `RoadSignsListScreen` i `RoadSignDetailScreen` w Jasnym Motywie — ekspozycja pobranych grafik PNG 1:1 ze `znaki-drogowe.pl` bez zbędnych podwójnych ramek, z szybkim filtrem podkategorii (np. w `Znaki dodatkowe`: *G-1..G-4*, *Urządzenia BRD U-**, *Kierowanie ruchem KP-**)
- **Status:** `- [ ]`
- **Cel:** Wykorzystać pełen potencjał wszystkich 418 znaków pobranych ze `znaki-drogowe.pl` w `RoadSignsListScreen` (`lib/features/signs/road_signs_list_screen.dart`) i `RoadSignDetailScreen`, dodając szybkie filtry podgrup (szczególnie w kategorii `additional`, która zawiera teraz znaki `G-*`, urządzenia BRD `U-*`, kierowanie ruchem przez policjanta `KP-*` oraz znaki tramwajowe `AT/BT`).
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/signs/road_signs_list_screen.dart`
  - `lib/features/signs/road_sign_detail_screen.dart`
  - `test/features/signs/road_signs_list_subfilters_test.dart` (nowy test)
- **Wymagania implementacyjne:**
  1. W `RoadSignsListScreen`: gdy wyświetlana kategoria zawiera więcej niż jedną rodzinę prefiksów kodów (np. w `additional`: `Wszystkie`, `Kolejowe (G)`, `Urządzenia BRD (U)`, `Policjant (KP)`, `Tramwajowe (AT/BT)`; w `traffic_lights`: `Wszystkie`, `Ogólne (S-1..S-7)`, `Kierunkowe (S-3a..h)`, `Autobusy i Tramwaje (SB/ST)`), wyświetl pod paskiem wyszukiwania poziomy pasek pigułek szybkiego filtrowania (`ChoiceChip`).
  2. W `RoadSignDetailScreen` w Jasnym Motywie wyeksponuj dużą tarczę `RoadSignBadge(size: 148, interactiveZoomOnTap: true)` na czystej białej karcie z wyraźnym rozdzieleniem: *Znaczenie prawne*, *Pułapka WORD*, *Taryfikator 2026*, *Znaki podobne (`confusedWithCodes`)* oraz *Powiązane pytania egzaminacyjne*.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/signs/road_signs_list_subfilters_test.dart test/features/signs/road_signs_test.dart`

---

### PROMPT 21: Minimalizacja `ExamHubScreen` (`lib/features/exam/exam_hub_screen.dart`) — główna karta *Egzamin Państwowy WORD 1:1* na górze, rząd 3 kafelków trybów (*Kreator Własny*, *Tryb Stresu WORD*, *Egzamin Wewnętrzny OSK*) oraz zwijana sekcja 40 arkuszy predefiniowanych
- **Status:** `- [ ]`
- **Cel:** Uporządkować zakładkę **„Egzamin” (`/exam`)**, aby kursant od razu widział główny przycisk startu oficjalnej symulacji WORD 1:1, 3 specjalne tryby egzaminacyjne obok siebie oraz czytelnie oddzieloną listę 40 arkuszy treningowych.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/exam/exam_hub_screen.dart`
  - `test/features/exam/exam_hub_minimal_layout_test.dart` (nowy test)
- **Wymagania implementacyjne:**
  1. W `ExamHubScreen` zastosuj hierarchię 3 czystych stref w Jasnym Motywie:
     - **Strefa 1 (Hero Egzaminu Państwowego WORD 1:1):** wyrazista karta z zasadami (`32 pytania • 20 podst. + 12 spec. • próg 68/74 pkt`), przełącznikiem trybu *Oficjalny WORD / Treningowy / Nagła Śmierć* i głównym przyciskiem startu.
     - **Strefa 2 (Tryby Specjalne Egzaminu):** przejrzyste karty wejścia do: *Kreatora Własnego Egzaminu (`/exam/custom`)*, *Trybu Stresu Egzaminacyjnego WORD (`ExamDifficultyMode.hardcoreWordStress`)* oraz *Oficjalnego Egzaminu Wewnętrznego OSK (`/osk/course` / `OskInternalExamScreen`)* i *Historii Egzaminów (`/exam/history`)*.
     - **Strefa 3 (40 Gotowych Arkuszy Egzaminacyjnych):** z filtrem statusu (*Wszystkie*, *Nieukończone*, *Zdane*, *Do poprawy*).
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/exam/exam_hub_minimal_layout_test.dart test/features/exam/hardcore_word_stress_exam_test.dart`

---

### PROMPT 22: Dopracowanie ekranów pytań `QuestionScreen` i `ExamQuestionScreen` w Jasnym Motywie — maksymalny kontrast treści pytania, ergonomiczne przyciski `TAK / NIE` i `A / B / C` z wyraźnym stanem `hover/selected` oraz czysta karta wyjaśnienia `ExamExplanationCard`
- **Status:** `- [ ]`
- **Cel:** Dopracować dwa najważniejsze ekrany w całej aplikacji (`QuestionScreen` i `ExamQuestionScreen` + `DesktopWordExamStationLayout`) pod kątem ergonomii w domyślnym Jasnym Motywie.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/learning/question_screen.dart`
  - `lib/features/exam/exam_question_screen.dart`
  - `lib/features/exam/widgets/desktop_word_exam_station_layout.dart`
  - `test/features/exam/desktop_word_exam_station_test.dart`
- **Wymagania implementacyjne:**
  1. W Jasnym Motywie przyciski odpowiedzi `TAK / NIE` oraz `A / B / C` mają białe tło `#FFFFFF`, wyraźny obrys `1.5px solid #CBD5E1` (na `hover`: `#2563EB` z tłem `#EFF6FF`), a odznaki skrótów klawiaturowych `KeyboardShortcutKeyBadge` (`T`, `N`, `A`, `B`, `C`) mają wygląd fizycznych klawiszy (`#F1F5F9` z dolnym obrysem `2px solid #CBD5E1`).
  2. Pasek powiązanych znaków drogowych `RelatedRoadSignsStrip` pod pytaniem prezentuje oryginalne grafiki PNG ze `znaki-drogowe.pl` na czystych białych kafelkach z natychmiastowym powiększeniem 1:1 po kliknięciu.
  3. Zachowaj 100% kompatybilności z testami `desktop_word_exam_station_test.dart` i `exam_keyboard_shortcuts_test.dart`.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/exam/desktop_word_exam_station_test.dart test/features/exam/exam_keyboard_shortcuts_test.dart`

---

### PROMPT 23: Uporządkowanie `ReviewCenterScreen` (`/saved`) w Jasnym Motywie — jeden wyraźny przycisk CTA *„Rozpocznij inteligentną powtórkę na dziś (X pytań)”* na górze + czyste karty *SM-2*, *Moje Błędy (+ Klinika Błędów AI)*, *Zapisane* i *Wskazówki*
- **Status:** `- [ ]`
- **Cel:** Sprawić, aby zakładka **„Powtórki” (`/saved` — `lib/features/saved/review_center_screen.dart`)** była natychmiast zrozumiała i prowadziła kursanta jednym kliknięciem do naprawy swoich błędów.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/saved/review_center_screen.dart`
  - `test/features/saved/review_center_daylight_ux_test.dart` (nowy test)
- **Wymagania implementacyjne:**
  1. Dodaj w `ReviewCenterScreen` bezpośredni skrót do **Kliniki Błędów AI (Terapia Naprawcza 3 min)** (`Key('review_center_open_mistake_clinic_btn')` -> `/osk/mistake-clinic`) w zakładce *Moje Błędy* oraz na górnym podsumowaniu, dzięki czemu kursant widzący swoje błędne pytania może w 1 kliknięcie włączyć spersonalizowaną terapię naprawczą AI.
  2. Dopracuj wygląd 4 zakładek (`Smart SM-2`, `Moje Błędy`, `Zapisane`, `Wskazówki`) w Jasnym Motywie (`#FFFFFF` karty, wyraźne odznaki punktowe `3 pkt / 2 pkt / 1 pkt`).
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/saved/review_center_daylight_ux_test.dart`

---

### PROMPT 24: Reorganizacja `ProfileScreen` (`lib/features/profile/presentation/profile_screen.dart`) w 3 czytelne sekcje w stylu iOS 18 / Revolut: **(1) Teczka Kursanta OSK**, **(2) Wygląd, Język i Dostępność**, **(3) Strefa Instruktora i Szkoły OSK**
- **Status:** `- [ ]`
- **Cel:** Uporządkować zakładkę **„Profil” (`/profile`)**, gromadząc w niej wszystkie sprawy organizacyjne kursanta (PKK, Przepustka do Auta QR, Karta Zajęć, Grafik Jazd, Voucher) oraz wydzielając na dole czystą strefę dla Instruktora/Szkoły Jazdy (Tablica 16:9, Kiosk, Portal Admina OSK, Oferta B2B).
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/profile/presentation/profile_screen.dart`
  - `test/features/profile/profile_screen_organization_test.dart` (nowy test)
- **Wymagania implementacyjne:**
  1. Dodaj w `ProfileScreen` nową, przejrzystą kartę sekcyjną **„Teczka Kursanta OSK i Formalności”** (`Key('profile_student_osk_folder_card')`) zawierającą szybkie kafelki/wiersze do:
     - *Cyfrowa Przepustka do Auta (Kod QR dla Instruktora)* (`Key('profile_open_car_pass_qr')` -> `/osk/car-pass`),
     - *Elektroniczna Karta Przeprowadzonych Zajęć (30h + 30h)* (`Key('profile_open_training_card')` -> `/osk/training-card`),
     - *Grafik i Rezerwacja Jazd Praktycznych* (`Key('profile_open_booking_schedule')` -> `/osk/booking`),
     - *Przewodnik Formalności PKK — 7 Kroków do Prawa Jazdy* (`Key('profile_open_pkk_guide')` -> `/osk/pkk-guide`),
     - *Parowanie Telefon ↔ Laptop (Kod QR Sync)* (`Key('profile_open_device_sync')` -> `/osk/device-sync`).
  2. Dodaj na dole `ProfileScreen` sekcję **„Strefa Wykładowcy i Szkoły Jazdy (OSK)”** (`Key('profile_instructor_zone_card')`) ze skrótami do:
     - *Tablica Wykładowcy / Rzutnik 16:9* (`ClassroomBoardScreen`),
     - *Stanowisko Egzaminacyjne Kiosk Biura OSK* (`/osk/kiosk`),
     - *Panel Administracyjny Kierownika i Instruktora OSK* (`/osk-admin`),
     - *Prezentacja i Kalkulator dla Szkół Jazdy B2B* (`/dla-szkol-jazdy`).
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/profile/profile_screen_organization_test.dart`

---

### PROMPT 25: Ujednolicenie etykiet i ikon w dolnym pasku `NavigationBar` (Mobile) oraz `DesktopSidebar` (`DesktopAppScaffold`) + skrót do Globalnej Wyszukiwarki `Cmd+K` i przełącznika `☀️/🌙` w panelu bocznym
- **Status:** `- [ ]`
- **Cel:** Zapewnić 100% spójności między nawigacją mobilną (`NavigationBar`) a desktopową (`DesktopSidebar`), dodając w `DesktopSidebar` przycisk szybkiego wyszukiwania `Szukaj wszędzie (Cmd+K)` otwierający `GlobalCommandPaletteDialog` oraz globalną obsługę skrótu klawiszowego `Cmd+K` / `Ctrl+K`.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/shared/layout/desktop_app_scaffold.dart`
  - `lib/core/router/app_router.dart`
  - `test/shared/layout/desktop_sidebar_command_palette_test.dart` (nowy test)
- **Wymagania implementacyjne:**
  1. W `DesktopSidebar` (`lib/shared/layout/desktop_app_scaffold.dart`) nad listą pozycji nawigacyjnych dodaj elegancki przycisk paska wyszukiwania `Key('desktop_sidebar_search_cmd_k_btn')` (*„🔍 Szukaj znaku, pytania, funkcji...  ⌘K”*), który po kliknięciu wywołuje `GlobalCommandPaletteDialog.show(context)`.
  2. W `DesktopAppScaffold` dodaj `CallbackShortcuts` obsługujący `SingleActivator(LogicalKeyboardKey.keyK, meta: true)` oraz `SingleActivator(LogicalKeyboardKey.keyK, control: true)`, otwierający `GlobalCommandPaletteDialog.show(context)` z dowolnego ekranu na laptopie.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/shared/layout/desktop_sidebar_command_palette_test.dart`

---

### PROMPT 26: Dopracowanie Jasnego Motywu w symulatorach 2D (`OskInteractiveIntersectionLabScreen`, `BrokenPrioritySimulatorScreen`, `OskManeuveringYardSimulatorScreen`, `OskBrakingDistancePhysicsLabScreen`) — czytelne nagłówki i panele sterowania wokół płótna symulatora
- **Status:** `- [ ]`
- **Cel:** Upewnić się, że wszystkie 4 zaawansowane symulatory 2D mają w Jasnym Motywie spójne, białe panele sterowania (`#FFFFFF` z obrysem `#E2E8F0` i cieniem `AppColors.lightCardShadows`), podczas gdy samo płótno drogi/asfaltu zachowuje realistyczny kontrast drogowy.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/osk/presentation/osk_interactive_intersection_lab_screen.dart`
  - `lib/features/signs/widgets/broken_priority_simulator.dart`
  - `lib/features/practical/presentation/osk_maneuvering_yard_simulator_screen.dart`
  - `lib/features/osk/presentation/osk_braking_distance_physics_lab_screen.dart`
- **Wymagania implementacyjne:**
  1. Sprawdź i zastąp wszelkie pozostałe sztywne ciemne tła paneli bocznych/dolnych wokół płótna symulatorów tokenami `context.appColors.card`, `context.appColors.background`, `context.appColors.textPrimary` i `context.appColors.border` (z zachowaniem ciemnego koloru samego asfaltu jezdni na `CustomPainter`).
  2. Zweryfikuj, że wszystkie 4 istniejące zestawy testów symulatorów przechodzą w 100%.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/osk/osk_interactive_intersection_lab_test.dart test/features/signs/broken_priority_simulator_test.dart test/features/practical/osk_maneuvering_yard_simulator_test.dart test/features/osk/osk_braking_distance_physics_lab_test.dart`

---

### PROMPT 27: Dopracowanie Jasnego Motywu w Panelu Administracyjnym OSK (`OskAdminPortalScreen`) i Landing Page B2B (`OskB2bLandingPageScreen`) — przełącznik Jasny/Ciemny dla biura OSK i wysoki kontrast tabel kursantów
- **Status:** `- [ ]`
- **Cel:** Dodać przełącznik `ThemeQuickTogglePill` w górnym pasku `OskAdminPortalScreen` (`/osk-admin`) oraz `OskB2bLandingPageScreen` (`/dla-szkol-jazdy`), zapewniając perfekcyjną czytelność tabel kursantów, kart KPI i generatora voucherów w jasnym oświetleniu biura OSK.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/features/osk_admin/presentation/osk_admin_portal_screen.dart`
  - `lib/features/osk_admin/presentation/osk_b2b_landing_page_screen.dart`
- **Wymagania implementacyjne:**
  1. W górnym pasku `OskAdminPortalScreen` obok przycisków akcji dodaj `ThemeQuickTogglePill`, aby kierownik biura OSK mógł przełączać panel między trybem dziennym (biurowym) a ciemnym jednym kliknięciem.
  2. Upewnij się, że wszystkie testy panelu admina i landing page B2B przechodzą w 100%.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/features/osk_admin/osk_admin_portal_screen_test.dart test/features/osk_admin/osk_b2b_landing_page_test.dart`

---

### PROMPT 28: Audyt i korekta mikro-interakcji, fokusów klawiaturowych (`FocusVisible`) i zaokrągleń (`18px` karty, `14px` przyciski, `12px` chipy) we wszystkich 5 głównych zakładkach
- **Status:** `- [ ]`
- **Cel:** Ujednolicić rytm wizualny (spacing `8 / 12 / 16 / 24 px`, promienie zaokrągleń i wyraźną obwódkę `focusColor` dla nawigacji klawiaturą `Tab`) w `AppTheme.lightTheme` i `AppTheme.darkTheme`.
- **Pliki do modyfikacji / utworzenia:**
  - `lib/core/theme/app_theme.dart`
  - `test/core/theme/app_theme_test.dart`
- **Wymagania implementacyjne:**
  1. W `AppTheme._buildTheme` skonfiguruj jawnie `focusColor: AppColors.primary.withValues(alpha: 0.14)`, `hoverColor: isDark ? Colors.white.withValues(alpha: 0.04) : AppColors.lightSurfaceHover`, `splashFactory: InkSparkle.splashFactory` (lub `InkRipple.splashFactory`) oraz `searchBarTheme` i `badgeTheme`.
  2. Dopisz w `test/core/theme/app_theme_test.dart` test weryfikujący kompletność nowych motywów komponentów (`tabBarTheme`, `tooltipTheme`, `popupMenuTheme`, `expansionTileTheme`, `lightCardShadows`) w `AppTheme.lightTheme`.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/core/theme/app_theme_test.dart`

---

### PROMPT 29: Automatyczny Test Strażnika Architektury UI/UX i Jasnego Motywu (`test/core/theme/daylight_ux_architecture_audit_test.dart`) — weryfikacja domyślnego `ThemeMode.light`, kontrastu WCAG, nawigacji 3-segmentowej w `/learn` i `/knowledge` oraz braku przepełnienia (`RenderFlex overflow`) na mobile `375×812` i desktopie `1440×900`
- **Status:** `- [ ]`
- **Cel:** Zabezpieczyć nową, zminimalizowaną architekturę UI/UX oraz Jasny Motyw automatycznym testem strażnika CI/CD.
- **Pliki do modyfikacji / utworzenia:**
  - `test/core/theme/daylight_ux_architecture_audit_test.dart` (nowy kompleksowy test audytowy)
- **Wymagania implementacyjne:**
  1. Test weryfikuje:
     - Domyślny `AppSettingsState().themeMode == ThemeMode.light` oraz współczynnik kontrastu WCAG luminancji pomiędzy `AppColors.lightTextPrimary` (`#0F172A`) a `AppColors.lightCard` (`#FFFFFF`) `>= 15.0` (WCAG AAA) oraz `AppColors.lightTextSecondary` (`#64748B`) a `AppColors.lightCard` `>= 4.5` (WCAG AA).
     - Renderowanie `DashboardScreen`, `Kategorie` (`/learn`), `RoadSignsHomeScreen` (`/knowledge`), `ExamHubScreen` (`/exam`) i `ProfileScreen` (`/profile`) w `AppTheme.lightTheme` na rozmiarach `375×812` (iPhone) oraz `1440×900` (Laptop 16:9) z **0 błędów `RenderFlex overflowed`**.
     - Obecność i działanie `DaylightSegmentedTabs` w `/learn` (3 segmenty) oraz `/knowledge` (3 segmenty: *Znaki*, *Symulatory & Ściąga*, *Plac WORD & Auto*), a także obecność `ThemeQuickTogglePill` i `GlobalCommandPaletteDialog`.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/core/theme/daylight_ux_architecture_audit_test.dart`

---

### PROMPT 30: 🏆 Finałowa Certyfikacja UI/UX Daylight Precision 2.0 — `flutter analyze` (0 błędów), 100% zielonych testów i produkcyjny build `flutter build web --release`
- **Status:** `- [ ]`
- **Cel:** Przeprowadzić pełną weryfikację regresyjną całej aplikacji po minimalizacji UI/UX i wdrożeniu Jasnego Motywu Daylight Precision 2.0 oraz zbudować produkcyjną paczkę Web.
- **Pliki do modyfikacji / utworzenia:**
  - `docs/CODE_MAP.md` (końcowa synchronizacja mapy kodu)
- **Wymagania implementacyjne:**
  1. Uruchom `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze` — musi zwrócić `No issues found!`.
  2. Uruchom zestaw testów UI/UX, motywu, znaków, dashboardu, nauki, egzaminu i profilu (`flutter test --no-pub test/core/theme/ test/shared/ test/features/dashboard/ test/features/signs/ test/features/learning/ test/features/exam/ test/features/profile/`) i napraw ewentualne regresje.
  3. Zbuduj wersję produkcyjną `export PATH="$HOME/flutter/bin:$PATH" && flutter build web --release`.
- **Weryfikacja:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub test/core/theme/ test/shared/ test/features/dashboard/ test/features/signs/`
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter build web --release`
