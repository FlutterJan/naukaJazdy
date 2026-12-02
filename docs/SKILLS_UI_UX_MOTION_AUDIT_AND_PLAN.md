# 🎨 Audyt 10 Skilli UI/UX, Animacji Apple i Edukacji + Plan Naprawy Aplikacji `nauka_jazdy`

> **Cel dokumentu:** Zestawienie 10 topowych skilli zainstalowanych w `.agents/skills/`, szczegółowy audyt rezerw w aplikacji `nauka_jazdy` przeprowadzony z ich użyciem oraz **15 gotowych, ultra-szczegółowych promptów naprawczych** (z podziałem na modele **Hydrogen / Neon** oraz **Carbon**) gotowych do uruchomienia w trybie `/run-workflow` lub pojedynczo.

---

## 1. Zainstalowane Skille w `.agents/skills/` (10/10)

| # | Nazwa Skilla | Źródło / Autor | Ścieżka w repozytorium | Zastosowanie w `nauka_jazdy` |
| :-: | :--- | :--- | :--- | :--- |
| 1 | **`apple-design`** | Emil Kowalski (`emilkowalski/skills`) | `.agents/skills/apple-design/SKILL.md` | Fizyka sprężynowa iOS, spójność przestrzenna, materiały, typografia, `reduceMotion` |
| 2 | **`emil-design-eng`** | Emil Kowalski (`emilkowalski/skills`) | `.agents/skills/emil-design-eng/SKILL.md` | Mikro-interakcje, stany press/hover, origin popoverów, dyscyplina detali UI |
| 3 | **`animate`** | Emil Kowalski (`emilkowalski/skills`) | `.agents/skills/animate/SKILL.md` | Dobór krzywych, czasów (`<= 300 ms`), przerywalności i animacji wejścia/wyjścia |
| 4 | **`gestures`** | Emil Kowalski (`emilkowalski/skills`) | `.agents/skills/gestures/SKILL.md` | Śledzenie palca 1:1 bez `setState` na każdy piksel, pęd rzutu (*velocity handoff*), snap-back |
| 5 | **`find-animation-opportunities`** | Emil Kowalski (`emilkowalski/skills`) | `.agents/skills/find-animation-opportunities/SKILL.md` | Wykrywanie skokowych przejść i odrzucanie zbędnych animacji (np. w egzaminie WORD) |
| 6 | **`mobile-native`** | Emil Kowalski (`emilkowalski/skills`) | `.agents/skills/mobile-native/SKILL.md` | Ergonomia mobilna, strefa kciuka, natywna fizyka przewijania, brak klikalnych konfliktów |
| 7 | **`ui-ux-pro-max`** | `nextlevelbuilder/ui-ux-pro-max-skill` | `.agents/skills/ui-ux-pro-max/SKILL.md` | Zasady `pro-rules.md`, cele dotyku `>= 44×44 px`, odstępy `>= 8 px`, stany ładowania |
| 8 | **`impeccable`** | Paul Bakaus (`pbakaus/impeccable`) | `.agents/skills/impeccable/SKILL.md` | `audit.native.md` / `craft-floor.md`: brak zagnieżdżonych kart, spójne cienie/ramki, kontrast |
| 9 | **`frontend-design`** | Anthropic (`anthropics/skills`) | `.agents/skills/frontend-design/SKILL.md` | Eliminacja *AI slop* (emoji jako ikony, nadmiar ALL-CAPS eyebrows, sztuczne numerki) |
| 10 | **`academy-guide`** | Anthropic (`anthropics/skills`) | `.agents/skills/academy-guide/SKILL.md` | Redukcja obciążenia poznawczego, zasada „cisza > szum”, progresywne odkrywanie treści |

---

## 2. Zbiorczy Raport Audytu (Wykryte Rezerwy i Problemy)

### Filar A: Fizyka Ruchu Apple & Gesty 1:1 (`apple-design`, `animate`, `gestures`, `find-animation-opportunities`)
1. **`lib/shared/widgets/app_card.dart:71, 204-209`**: `AnimatedScale` używa sztywnego `Duration(milliseconds: 120)` + `Curves.easeOutCubic` i **nie sprawdza `MediaQuery.disableAnimationsOf(context)`**.
2. **`lib/shared/widgets/daylight_segmented_tabs.dart:206-209, 294-307`**: Każda zakładka animuje tło niezależnie przez `AnimatedContainer`, zamiast płynnego przesuwnego wskaźnika („sliding pill”) w `Stack`.
3. **`lib/features/learning/flashcards_screen.dart:695, 975-1002`**: `onHorizontalDragUpdate` wywołuje `setState` na każdy piksel ruchu; poniżej progu (`90 px`) karta skacze do `0.0` bez sprężyny, a po przekroczeniu progu znika bez przekazania prędkości rzutu (*velocity handoff*).
4. **`lib/features/learning/flashcards_screen.dart:1005-1063`**: Obrót 3D przez `AnimatedSwitcher` trwa `420 ms` (za wolno dla częstej akcji), używa `Curves.easeInCubic` i jest nieprzerywalny; brak głębi stosu kolejnej karty pod spodem.
5. **`lib/features/signs/widgets/road_sign_badge.dart:102-137, 199-247, 311-591`**: Brak `Hero` z tarczy do modalu 1:1, brak reakcji skali na `onTapDown`, brak `InteractiveViewer` i gestu `swipe-to-dismiss` w `_RoadSignZoomDialog`.
6. **`lib/features/learning/question_screen.dart:387-391, 472-476, 735-748, 806-818, 1095-1105`**: Przejścia `PageView` i `LinearProgressIndicator` ignorują `disableAnimationsOf`; sekcje po odpowiedzi (`RelatedRoadSignsStrip`, `_MatchedOskLectureBridgeCard`) i `PjmPipOverlay` pojawiają się skokowo.
7. **`lib/features/exam/exam_question_screen.dart:391-394, 1434-1440, 2565-2589`**: `_pulseController` pulsuje mimo `disableAnimationsOf`; `_isExitingQuestion` podmienia wideo na `SizedBox.shrink()` przed `pushReplacement`; `TweenAnimationBuilder` na pasku czasu ma `begin == end`.
8. **`lib/features/osk/presentation/osk_lecture_player_screen.dart:202-219, 1151-1154, 1886-1932`**: `_goToSlide` podmienia slajd bez kierunkowego przejścia `180 ms`, a panel dwujęzyczny i wyjaśnienie mikro-pytania pojawiają się skokowo.

### Filar B: Mobile-Native, Kontrast WCAG & Craft Floor (`mobile-native`, `emil-design-eng`, `ui-ux-pro-max`, `impeccable`, `frontend-design`)
9. **Kontrast WCAG AA (< 4.5:1) (`lib/core/theme/app_colors.dart:13, 20, 27, 41, 72-73, 196`)**: W trybie ciemnym `#2563EB` na `#111827` ma ~3.43:1 (a na `#1F2937` ~2.94:1). W trybie jasnym `warning` (~2.24:1), `success` (~2.66:1) i `secondary` (~2.75:1) używane są bezpośrednio jako kolor drobnego tekstu na jasnych kartach.
10. **Za małe cele dotyku (< 44×44 px) i ciasne odstępy (< 8 px)**: Linki w banerze prawnym (`dashboard_screen.dart:2019-2048`, `profile_screen.dart:806-808`), pille w `_DashboardTopBar` (`877-881, 964-968`), `_ThematicGroupFilterPill` (`kategorie.dart:1152, 1239`, `minHeight: 32`), `_FormatActionCard` (`exam_hub_screen.dart:1985-1987`), przycisk wtórny w `_SimulatorToolCard` (`road_signs_home_screen.dart:2177-2180`).
11. **Konflikty klikalne i zagnieżdżone karty**: `_SpecialModeTileCard` (`exam_hub_screen.dart:1679, 1741`) i `_FormatActionCard` (`1917, 1979`) mają zdublowane `onTap` na karcie i przycisku; `_SimulatorToolCard` (`road_signs_home_screen.dart:2073, 2169`) ma zagnieżdżony `InkWell`; `UnifiedHeroNextStepCard` (`dashboard_screen.dart:1161-1466`) zagnieżdża karty w karcie.
12. **Strefa kciuka, typografia < 12 px, stany ładowania i *AI slop***: Surowe `TextStyle` (`10–11.5 px`) w `dashboard_screen.dart`, `exam_hub_screen.dart`, `road_signs_home_screen.dart`, `profile_screen.dart`; białe tła pod znakami w Dark Mode (`road_signs_home_screen.dart:759, 1563`); wymuszony `BouncingScrollPhysics()` na Androidzie; brak szkieletów ładowania; emoji `🛡️`/`🔥` i nadmiarowe ALL-CAPS eyebrows w `exam_hub_screen.dart`; wyszukiwarka znaków w `road_signs_home_screen.dart:478` umieszczona nad zakładkami zamiast wewnątrz zakładki `Znaki`.

### Filar C: UX Edukacyjny & Pętle Powtórek (`academy-guide`)
13. **Rozjechana pętla SM-2 w Fiszkach (`lib/features/learning/flashcards_screen.dart:182-207, 629-635, 684-723, 1114-1160`)**: `FlashcardProgressStore` nadpisuje harmonogram `SpacedRepetitionService` sztywnymi dniami (`+1/+4`), przyciski samooceny `[1]/[2]/[3]` są widoczne przed odwróceniem karty, a gest swipe obsługuje tylko 2 z 3 stanów.
14. **Brak podsumowania sesji i spójnego SM-2 w Pułapkach i Powtórkach (`exam_traps_screen.dart:1156, 1249, 1538, 1694`, `review_center_screen.dart:2014, 2067`)**: `ExamTrapSolverScreen` i `ReviewQuestionSessionScreen` zamykają ekran po ostatnim pytaniu bez podsumowania, nie aktualizują `SpacedRepetitionService`, a `ExamTrapBadge` pokazuje na sztywno `(3 pkt)` nawet przy pytaniach za 2 pkt.
15. **Przeładowany slajd i myląca blokada Etapu 4 (`osk_lecture_player_screen.dart:234-278, 1053-1160`, `osk_course_roadmap_screen.dart:435, 1842-1858, 1978`)**: Na slajdzie e-wykładu 14 bloków konkuruje o uwagę; przycisk Etapu 4 ma wygląd zablokowanego (`kłódka`), ale pozwala wejść w egzamin bez sprawdzenia warunków; `_OskCourseToolsSection` jest domyślnie rozwinięta (`_isExpanded = true`).

---

## 3. Plan Naprawy — 15 Promptów Wykonawczych (Hydrogen / Neon / Carbon)

> **Dobór modeli (maksymalna oszczędność tokenów przy jakości AAA):**
> - **Hydrogen / Neon** (11 promptów): deterministyczne poprawki tokenów kontrastu, celów dotyku `>= 44 px`, stanów ładowania, usuwania *AI slop*, kompaktowania kart i mikro-animacji z gotową specyfikacją.
> - **Carbon** (4 prompty oznaczone `[CARBON]`): zadania wymagające projektowania fizyki `SpringSimulation`, 1:1 śledzenia gestów bez przebudów `setState` oraz spójnego scalania algorytmu SM-2 między repozytoriami.

---

### BLOK S1: Kontrast WCAG, Typografia i Fundamenty Apple Motion

#### `[HYDROGEN / NEON]` PROMPT S01: Tokeny tekstowe WCAG AA (>= 4.5:1) w `AppColors` / `AppColorExtension` oraz eliminacja mikro-typografii < 12 px
- **Cel:** Zapewnić 100% zgodności kontrastu tekstu z WCAG AA w trybie jasnym i ciemnym oraz podnieść najmniejsze etykiety tekstowe do `>= 12 px`.
- **Pliki:** `lib/core/theme/app_colors.dart`, `lib/core/theme/app_theme.dart`, `lib/features/dashboard/dashboard_screen.dart`, `lib/features/exam/exam_hub_screen.dart`, `lib/features/signs/road_signs_home_screen.dart`, `lib/features/profile/presentation/profile_screen.dart`, `test/core/theme/app_theme_test.dart`.
- **Instrukcje:**
  1. W `AppColorExtension` dodaj semantyczne tokeny do tekstu na kartach/tłach: `primaryText` (Light `#1D4ED8`, Dark `#60A5FA`), `successText` (Light `#047857`, Dark `#34D399`), `warningText` (Light `#B45309`, Dark `#FBBF24`), `secondaryText` (Light `#0369A1`, Dark `#38BDF8`), `textCaption` (Light `#475569`, Dark `#CBD5E1`).
  2. Zaktualizuj `app_theme.dart` (`navigationBarTheme`, `textButtonTheme`, `tabBarTheme`) oraz drobne etykiety statusów w `dashboard_screen.dart`, `exam_hub_screen.dart`, `profile_screen.dart`, aby używały nowych tokenów `*_Text` zamiast surowych `warning`/`success`/`primary` jako koloru małego tekstu.
  3. Zamień surowe `TextStyle(fontSize: 10..11.5)` we wskazanych 4 ekranach na `AppTypography.bodySmall` / `AppTypography.labelMedium` (`>= 12 px`) z jawnym kolorem z `context.appColors`.
- **Weryfikacja:** `flutter analyze` + `flutter test --no-pub test/core/theme/app_theme_test.dart test/core/theme/daylight_ux_architecture_audit_test.dart`.

#### `[CARBON]` PROMPT S02: Fizyka sprężynowa `SpringSimulation` + `reduceMotion` w `AppCard` i przesuwny wskaźnik przestrzenny w `DaylightSegmentedTabs`
- **Cel:** Zastąpić sztywne krzywe `Curves.easeOutCubic` w `AppCard` i przeskakujące podświetlenie w `DaylightSegmentedTabs` płynnym, przerywalnym ruchem sprężynowym w stylu Apple (`apple-design`, `animate`).
- **Pliki:** `lib/shared/widgets/app_card.dart`, `lib/shared/widgets/daylight_segmented_tabs.dart`, `test/shared/widgets/daylight_segmented_tabs_test.dart`.
- **Instrukcje:**
  1. W `AppCard`: zastąp `AnimatedScale` kontrolerem `AnimationController.unbounded` + `SpringSimulation(SpringDescription.withDampingRatio(mass: 1.0, stiffness: 520.0, ratio: 1.0), ...)` sterującym `Transform.scale`. Gdy `MediaQuery.disableAnimationsOf(context)` jest `true`, całkowicie wyłącz skalowanie (`scale == 1.0`).
  2. W `DaylightSegmentedTabs`: dodaj w `Stack` wspólny przesuwny wskaźnik („sliding pill”), który płynnie przesuwa się między segmentami (zarówno po kliknięciu, jak i strzałkach klawiatury w `_handleKeyEvent`), a przy `disableAnimationsOf(context)` przeskakuje natychmiastowo.
- **Weryfikacja:** `flutter analyze` + `flutter test --no-pub test/shared/widgets/daylight_segmented_tabs_test.dart test/core/theme/daylight_ux_architecture_audit_test.dart`.

#### `[HYDROGEN / NEON]` PROMPT S03: Cele dotyku `>= 44×44 px`, odstępy `>= 8 px` i eliminacja podwójnych klikalnych obszarów
- **Cel:** Doprowadzić wszystkie interaktywne pille, linki i przyciski wtórne do minimum `44×44 px` oraz usunąć konflikty zagnieżdżonych `InkWell` / podwójnych fokusów.
- **Pliki:** `lib/features/dashboard/dashboard_screen.dart`, `lib/kategorie.dart`, `lib/features/exam/exam_hub_screen.dart`, `lib/features/signs/road_signs_home_screen.dart`, `lib/features/profile/presentation/profile_screen.dart`.
- **Instrukcje:**
  1. Wymuś `ConstrainedBox(minWidth: 44, minHeight: 44)` (lub `MaterialTapTargetSize.padded`) na linkach prawnych (`dashboard_screen.dart:2019, 2044`, `profile_screen.dart:806`), pillach w `_DashboardTopBar`, `_ThematicGroupFilterPill` i chipach w `kategorie.dart` (zwiększ odstęp między chipami z `6` na `8 px`), `_ModeToggleOption` i `_FormatActionCard` w `exam_hub_screen.dart` oraz wtórnym przycisku `_SimulatorToolCard` w `road_signs_home_screen.dart:2177`.
  2. W `_SpecialModeTileCard` i `_FormatActionCard` (`exam_hub_screen.dart`) usuń duplikację `onTap` (zostaw jedno źródło kliknięcia i jedną etykietę w drzewie `Semantics`), a w `_SimulatorToolCard` (`road_signs_home_screen.dart`) rozdziel oba przyciski bez zagnieżdżania `InkWell` w `InkWell`.
- **Weryfikacja:** `flutter analyze` + `flutter test --no-pub test/features/exam/exam_hub_minimal_layout_test.dart test/features/signs/road_signs_home_segmented_ux_test.dart test/features/learning/thematic_categories_grouping_test.dart`.

---

### BLOK S2: Fiszki, Znaki 1:1 i Płynne Gesty

#### `[CARBON]` PROMPT S04: Fiszki 1:1 bez `setState` na ruch — `SpringSimulation` swipe z pędem rzutu, obrót 3D `<= 280 ms` i stos kart
- **Cel:** Przebudować fizykę gestów w `FlashcardsScreen` wg zasad `gestures` i `apple-design`: 0 wywołań `setState` podczas przesuwania palcem, płynny snap-back i odlot karty z prędkością rzutu.
- **Pliki:** `lib/features/learning/flashcards_screen.dart`, `test/features/learning/flashcards_legal_and_svg_test.dart`.
- **Instrukcje:**
  1. Zastąp `_dragOffsetX` kontrolerem `AnimationController.unbounded` (lub `ValueNotifier<double>`) + `AnimatedBuilder` wokół `Transform.translate`/`rotate`. W `onHorizontalDragStart` zatrzymaj trwającą animację (łapanie karty w locie).
  2. W `onHorizontalDragEnd` uruchom `SpringSimulation` z `velocity = details.velocity.pixelsPerSecond.dx`: przy decyzji odlot poza ekran (`ratio: 0.85`), przy rezygnacji płynny powrót do `0.0` (`ratio: 0.92`).
  3. Zmień obrót karty (`_isFlipped`) na dedykowany kontroler (~`250 ms` sprężyna / `easeOutCubic`), dodaj subtelną kartę pod spodem (`scale: 0.95 -> 1.0` sprzężone z przesunięciem) i płynną interpolację przezroczystości plakietki swipe od `0 px`. Respektuj `disableAnimationsOf(context)`.
- **Weryfikacja:** `flutter analyze` + `flutter test --no-pub test/features/learning/flashcards_legal_and_svg_test.dart`.

#### `[CARBON]` PROMPT S05: Naprawa pętli SM-2 w Fiszkach, blokada przedwczesnej oceny przed flipem i progresywny rewers
- **Cel:** Zsynchronizować `FlashcardProgressStore` z `SpacedRepetitionService` oraz zmniejszyć przeciążenie poznawcze rewersu (`academy-guide`).
- **Pliki:** `lib/features/learning/flashcards_screen.dart`, `test/features/learning/flashcards_legal_and_svg_test.dart`.
- **Instrukcje:**
  1. Przed odwróceniem karty (`!_isFlipped`) pokaż na dole jeden czytelny przycisk `Odwróć kartę i sprawdź odpowiedź` zamiast 3 aktywnych przycisków samooceny `[1]/[2]/[3]`.
  2. Połącz zapis decyzji z rzeczywistą datą `nextReviewAt` z `SpacedRepetitionService.recordAnswer`, a karty ocenione jako `dontRemember` wsuwaj ponownie po 3–5 kartach w bieżącej sesji.
  3. Na `_FlashcardBackFace` domyślnie eksponuj poprawną odpowiedź + krótkie uzasadnienie; `Podstawa prawna` i `Pułapka WORD` umieść w zwijanym/kompaktowym panelu kontekstu egzaminacyjnego.
- **Weryfikacja:** `flutter analyze` + `flutter test --no-pub test/features/learning/flashcards_legal_and_svg_test.dart`.

#### `[HYDROGEN / NEON]` PROMPT S06: `RoadSignBadge` — `Hero` do modalu 1:1, press feedback `scale(0.96)`, `InteractiveViewer` i `swipe-to-dismiss`
- **Cel:** Nadać powiększaniu znaków drogowych fizyczną ciągłość przestrzenną w stylu iOS Photos/App Store (`apple-design`, `gestures`).
- **Pliki:** `lib/features/signs/widgets/road_sign_badge.dart`, `test/features/signs/road_signs_test.dart`.
- **Instrukcje:**
  1. Dodaj w `RoadSignBadge` lekkie skalowanie `0.96` przy `onTapDown` (tylko gdy `interactiveZoomOnTap == true` i `!disableAnimationsOf`).
  2. Owiń tarczę znaku w `Hero` z unikalnym tagiem (przekazanym do `_RoadSignZoomDialog`, wyłączonym przy `disableAnimationsOf` lub gdy tag koliduje z innymi kartami).
  3. Wewnątrz `_RoadSignZoomDialog` owiń tarczę `210 px` w `InteractiveViewer(minScale: 1.0, maxScale: 3.0)` i dodaj pionowy gest przesuwania okna zamykający modal po przekroczeniu progu (lub sprężynowy powrót do środka).
- **Weryfikacja:** `flutter analyze` + `flutter test --no-pub test/features/signs/road_signs_test.dart`.

---

### BLOK S3: Ekrany Nauki, Egzaminu i Wykładów OSK

#### `[HYDROGEN / NEON]` PROMPT S07: `QuestionScreen` — pełne wsparcie `reduceMotion`, płynne pojawianie się znaków/wykładów oraz animowany `PjmPipOverlay`
- **Cel:** Usunąć skokowe pojawianie się sekcji po odpowiedzi oraz naprawić ignorowanie `MediaQuery.disableAnimationsOf(context)` w przejściach `PageView` i pasku postępu.
- **Pliki:** `lib/features/learning/question_screen.dart`, `test/features/learning/` (odpowiednie testy ekranu pytań).
- **Instrukcje:**
  1. W `_goToPrevious`, `_goToNext` i `TweenAnimationBuilder` paska postępu sprawdź `MediaQuery.disableAnimationsOf(context)` (użyj `jumpToPage` i `Duration.zero`).
  2. Owiń `RelatedRoadSignsStrip` i `_MatchedOskLectureBridgeCard` po odpowiedzi w płynne wejście (`AnimatedSize` + `FadeTransition`, `200 ms`, `Curves.easeOutCubic`, `Duration.zero` dla `reduceMotion`).
  3. W `_QuestionBottomBar` zastosuj `AnimatedContainer` (`180 ms`) przy zmianie stanu `Pomiń -> Następne pytanie`, a `PjmPipOverlay` dodaj wejście ze skali `0.94` i płynne dokowanie po puszczeniu palca.
- **Weryfikacja:** `flutter analyze` + `flutter test --no-pub test/features/learning/`.

#### `[HYDROGEN / NEON]` PROMPT S08: `ExamQuestionScreen` — eliminacja mignięcia wideo przy wyjściu, `reduceMotion` dla pulsowania i naprawa `TweenAnimationBuilder`
- **Cel:** Zlikwidować pustą klatkę wideo (`_isExitingQuestion`) oraz szanować `disableAnimationsOf(context)` na zegarze egzaminacyjnym WORD.
- **Pliki:** `lib/features/exam/exam_question_screen.dart`, `test/features/exam/desktop_word_exam_station_test.dart`, `test/features/exam/hardcore_word_stress_exam_test.dart`.
- **Instrukcje:**
  1. Zastąp tymczasowy `SizedBox.shrink()` przy `_isExitingQuestion` płynnym przejściem lub zachowaniem ostatniej klatki do zakończenia `pushReplacement`, eliminując mignięcie layoutu.
  2. W `_pulseController` sprawdź `MediaQuery.disableAnimationsOf(context)` — przy włączonej redukcji ruchu nie uruchamiaj `.repeat()`, zostaw jedynie statyczną zmianę koloru ostrzegawczego.
  3. Napraw `TweenAnimationBuilder<Color?>` i `TweenAnimationBuilder<double>` na pasku czasu (usuń zbędne `begin == end`, dodaj `curve: Curves.easeOutCubic` i `Duration.zero` przy `reduceMotion`).
- **Weryfikacja:** `flutter analyze` + `flutter test --no-pub test/features/exam/desktop_word_exam_station_test.dart test/features/exam/hardcore_word_stress_exam_test.dart`.

#### `[HYDROGEN / NEON]` PROMPT S09: `OskLecturePlayerScreen` — kierunkowe przejścia slajdów, redukcja obciążenia poznawczego i czytelne mikro-pytanie
- **Cel:** Zmniejszyć przytłoczenie długą kolumną na slajdzie e-wykładu (`academy-guide`) oraz wygładzić przejścia slajdów i trybu skupienia (`animate`).
- **Pliki:** `lib/features/osk/presentation/osk_lecture_player_screen.dart`, `test/features/osk/osk_lecture_player_screen_test.dart`, `test/features/osk/osk_lecture_player_v2_test.dart`.
- **Instrukcje:**
  1. Dodaj lekkie przejście (`AnimatedSwitcher`, `180 ms`, `Curves.easeOutCubic`, wyłączone przy `disableAnimationsOf`) podczas zmiany slajdu w `_goToSlide` oraz `AnimatedSize` + `FadeTransition` dla `_bilingualModeEnabled` i `osk_lecture_inline_explanation`.
  2. Zgrupuj bloki drugorzędne (`Zestawienie porównawcze`, `Jak zapamiętać`, `W praktyce`) w rozwijaną lub zakładkową sekcję kontekstową (domyślnie zachowując widoczność na desktopie `>= 1024 px` i kompaktowość na mobile, bez łamania kluczy testów w `osk_lecture_player_v2_test.dart`).
  3. W `inlineCheck` zapamiętuj pierwszą odpowiedź użytkownika jako metrykę zrozumienia i pokazuj jasny stan przycisków przed kliknięciem „Następny slajd”.
- **Weryfikacja:** `flutter analyze` + `flutter test --no-pub test/features/osk/osk_lecture_player_screen_test.dart test/features/osk/osk_lecture_player_v2_test.dart`.

---

### BLOK S4: Architektura Kart, Anti-Slop, Stany Ładowania i Pętle Treningowe

#### `[HYDROGEN / NEON]` PROMPT S10: Spójność kontenerów kart (`craft-floor.md`), usunięcie zagnieżdżonych kart na Dashboardzie i w Profilu
- **Cel:** Zlikwidować mieszanie 3 różnych stylów kart (`AppCard`, `_ProfileIosGroupedCard`, surowy `Card` z radius `22`) oraz „karty w karcie” w `UnifiedHeroNextStepCard`.
- **Pliki:** `lib/shared/widgets/app_card.dart`, `lib/features/dashboard/dashboard_screen.dart`, `lib/features/profile/presentation/profile_screen.dart`.
- **Instrukcje:**
  1. W `UnifiedHeroNextStepCard` (`dashboard_screen.dart`) zamień wewnętrzne obramowane mini-karty (`unified_hero_daily_streak_strip`, `dashboard_expand_ai_plan_toggle` itp.) na lekkie sekcje oddzielone subtelnym tłem `colors.surfaceElevated` lub linią `Divider` (zero podwójnych ramek w karcie).
  2. W `ProfileScreen` ujednolić surowe `Card(shape: radius 22)` i `_ProfileIosGroupedCard` do spójnego stylu `AppCard` (`borderRadius: 18`, jedna metoda separacji: ramka albo cień).
  3. W `AppCard` i `_SheetOptionTile` (`dashboard_screen.dart:2089`) dodaj obsługę `MediaQuery.disableAnimationsOf(context)`.
- **Weryfikacja:** `flutter analyze` + `flutter test --no-pub test/core/theme/daylight_ux_architecture_audit_test.dart test/features/profile/profile_screen_organization_test.dart`.

#### `[HYDROGEN / NEON]` PROMPT S11: Eliminacja *AI slop* (emoji, ALL-CAPS eyebrows, zbędne numerki sekcji) i naprawa semantyki (`Semantics`)
- **Cel:** Zastąpić emoji `🛡️`/`🔥` ikonami wektorowymi, usunąć krzykliwe etykiety ALL-CAPS oraz uzupełnić brakujące role `Semantics` (`frontend-design`, `ui-ux-pro-max`).
- **Pliki:** `lib/features/exam/exam_hub_screen.dart`, `lib/features/dashboard/dashboard_screen.dart`, `lib/features/profile/presentation/profile_screen.dart`.
- **Instrukcje:**
  1. W `exam_hub_screen.dart` zamień emoji w tekstach (`🛡️`, `🔥`) na ikony wektorowe (`Icons.verified_user_outlined`, `Icons.local_fire_department_rounded`), zamień nadmiarowe ALL-CAPS eyebrows na czytelny Sentence case bez separatorów `•`.
  2. W `profile_screen.dart` (`_ProfileSectionGroupHeader`) usuń dekoracyjną numerację `1 / 2 / 3` dla niezależnych sekcji ustawień, zostawiając ikony tematyczne.
  3. Dodaj `Semantics(button: true, selected: isSelected, excludeSemantics: true)` w `_SheetOptionTile`, opis `Semantics` na pigułce serii dni w `_DashboardTopBar` oraz `Semantics(link: true)` dla linków rządowych.
- **Weryfikacja:** `flutter analyze` + `flutter test --no-pub test/features/exam/exam_hub_minimal_layout_test.dart test/features/profile/profile_screen_organization_test.dart`.

#### `[HYDROGEN / NEON]` PROMPT S12: `RoadSignsHomeScreen` — przeniesienie wyszukiwarki do zakładki `Znaki`, adaptacja Dark Mode i natywna fizyka przewijania
- **Cel:** Naprawić logikę zakresu wyszukiwarki znaków, usunąć białe „łatki” pod znakami w trybie ciemnym oraz przywrócić natywną fizykę przewijania Android/iOS (`mobile-native`).
- **Pliki:** `lib/features/signs/road_signs_home_screen.dart`, `test/features/signs/road_signs_home_segmented_ux_test.dart`, `test/features/signs/road_signs_test.dart`.
- **Instrukcje:**
  1. Przenieś `TextField(key: Key('signs_global_search_field'))` poniżej `DaylightSegmentedTabs` wyłącznie do zakładki `0 (Znaki)`, aby nie zajmował miejsca na `Symulatory & Ściąga` i `Plac WORD & Auto`.
  2. Zastąp sztywne `Colors.white` na kontenerach miniatur znaków (`L759, L1563`) adaptacyjnym kolorem (np. `isDark ? colors.surfaceElevated : Colors.white`) i ustaw `surfaceTintColor: Colors.transparent` w `AppBar`.
  3. Usuń wymuszone `BouncingScrollPhysics()`, używając domyślnej fizyki platformy.
- **Weryfikacja:** `flutter analyze` + `flutter test --no-pub test/features/signs/road_signs_home_segmented_ux_test.dart test/features/signs/road_signs_test.dart`.

#### `[HYDROGEN / NEON]` PROMPT S13: Stany ładowania (bez migających zer i skoków CLS) oraz obsługa pustych działów/filtrów
- **Cel:** Zastąpić tymczasowe `0%` / `0 / 0 pytań` oraz gołe `CircularProgressIndicator` eleganckimi szkieletami ładowania i czytelnymi komunikatami pustych stanów (`ui-ux-pro-max`).
- **Pliki:** `lib/features/dashboard/dashboard_screen.dart`, `lib/kategorie.dart`, `lib/features/signs/road_signs_home_screen.dart`, `lib/features/exam/exam_hub_screen.dart`.
- **Instrukcje:**
  1. Na `DashboardScreen`: przed pełną inicjalizacją repozytoriów renderuj subtelny stan ładowania / shimmer na licznikach zamiast fałszywych `0%`.
  2. W `kategorie.dart`: przy pustej liście pytań dla działu (`questions.isEmpty`) wyświetl czytelny `SnackBar` zamiast cichego `return`, a zamiast gołego `CircularProgressIndicator()` użyj listy szkieletów kart.
  3. W `RoadSignsHomeScreen`: zarezerwuj stałą wysokość dla pigułki licznika znaków podczas ładowania (zero CLS), a w `ExamHubScreen` w pustym stanie filtra podaj nazwę aktywnego filtra i przycisk resetu.
- **Weryfikacja:** `flutter analyze` + `flutter test --no-pub test/core/theme/daylight_ux_architecture_audit_test.dart test/features/learn/kategorie_screen_test.dart`.

#### `[HYDROGEN / NEON]` PROMPT S14: Naprawa pętli treningowej w `Top 100 Pułapek`, `ReviewCenterScreen` i blokady Etapu 4 OSK
- **Cel:** Zamknąć pętle nauki w Pułapkach WORD i Powtórkach (podsumowanie sesji + zapis SM-2) oraz naprawić mylącą kłódkę Etapu 4 (`academy-guide`).
- **Pliki:** `lib/features/learning/exam_traps_screen.dart`, `lib/features/saved/review_center_screen.dart`, `lib/features/osk/presentation/osk_course_roadmap_screen.dart`.
- **Instrukcje:**
  1. W `exam_traps_screen.dart`: dodaj filtr `Nieopanowane (X)`, dynamiczną punktację (`2 pkt` / `3 pkt`) na `ExamTrapBadge`, zapis przez `SpacedRepetitionService.recordAnswer`, ekran podsumowania po `ExamTrapSolverScreen` oraz dialog ostrzegawczy przy nieodpowiedzianych pytaniach w wyzwaniu 32 pytań.
  2. W `review_center_screen.dart`: w `ReviewQuestionSessionScreen` dopisz aktualizację `SpacedRepetitionService.recordAnswer`, obsługę powrotu pominiętych pytań na koniec sesji oraz kartę podsumowania po ostatnim pytaniu; wyeliminuj duplikację CTA w `_ReviewCenterTopSummary`.
  3. W `osk_course_roadmap_screen.dart`: w `_Stage4InternalExamCard` zablokuj lub wyraźnie oddziel tryb próbny od oficjalnego egzaminu wymagającego ukończenia Etapów 1–3, a `_OskCourseToolsSectionState._isExpanded` ustaw domyślnie na `false`.
- **Weryfikacja:** `flutter analyze` + `flutter test --no-pub test/features/learning/exam_traps_curated_audit_test.dart test/features/saved/review_center_daylight_ux_test.dart test/features/osk/osk_course_roadmap_screen_test.dart`.

#### `[CARBON]` PROMPT S15: Końcowy Audyt Certyfikacyjny 10 Skilli — Testy Regresyjne, Chrome DevTools Web Check i `flutter build web --release`
- **Cel:** Zweryfikować wszystkie wdrożone poprawki S01–S14 na żywej aplikacji Web (Chrome DevTools) i w pełnym pakiecie testów Fluttera.
- **Pliki:** `docs/CODE_MAP.md`, `test/core/theme/daylight_ux_architecture_audit_test.dart`.
- **Instrukcje:**
  1. Uruchom `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze` oraz pełny zestaw testów UI/UX, gestów, SM-2 i dostępności.
  2. Zbuduj `flutter build web --release` i zweryfikuj przez Chrome DevTools brak błędów konsoli, brak przepełnień na `375×812` oraz `1440×900` w jasnym i ciemnym motywie.
- **Weryfikacja:** `flutter analyze` (`No issues found!`) + 100% `PASS` w testach + udany build Web.
