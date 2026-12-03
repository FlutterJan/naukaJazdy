# 🛠️ PRODUCTION_BLOCKERS_REPAIR_PLAN.md — Master-Plan Naprawy B2C, B2B OSK, UI/UX i Fizyki Ruchu (v2.0 Principal-Engineer Edition)

> **INSTRUKCJA STERUJĄCA DLA ORCHESTRATORA / AGENTA (TRYB SNAJPERA):**
> 1. Zawsze zaczynaj od przeczytania `docs/CODE_MAP.md` oraz pierwszego nieukończonego zadania `- [ ]` w Tablicy Postępu poniżej.
> 2. **Ekonomia tokenów:** Czytaj **WYŁĄCZNIE** pliki i zakresy linii (`StartLine..EndLine`) podane w sekcji `Kontekst Oszczędności Tokenów` danego promptu. Nie skanuj całego repozytorium (`find`, szerokie `grep`)!
> 3. **Zero prowizorki i halucynacji:** Realizuj **100%** wymagań promptu i przestrzegaj sekcji `ZAKAZ SKRÓTÓW I HALUCYNACJI` (zero `// TODO`, zero `dynamic`, brak bezpośredniego `dart:io` w `lib/` — używaj `PlatformEnv`, pełna obsługa `ThemeMode.light` i `ThemeMode.dark`, `MediaQuery.disableAnimationsOf(context)`, zachowanie istniejących kluczy `Key(...)`).
> 4. **Transakcyjność po każdym zadaniu:** uruchom `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`, uruchom dedykowane testy z sekcji `Obowiązkowe Testy i Komenda Weryfikacji`, dopisz 1 zwięzłą linijkę do `docs/CODE_MAP.md`, odhacz `- [x]` w **obu** miejscach w `docs/PRODUCTION_BLOCKERS_REPAIR_PLAN.md` (Tablica Postępu + `- **Status:**` w nagłówku promptu) i wykonaj `git add -A && git commit -m "Repair: ukończono zadanie [numer]"`.

---

## 1. Diagnoza Krytycznych Blokerów B2C i B2B

| # | Obszar | Problem w obecnym kodzie | Realny skutek (B2C / B2B) | Prompty |
| :-: | :--- | :--- | :--- | :--- |
| **1** | **Brak prawdziwej chmury OSK** | `OskCloudSyncService` domyślnie używa `LocalSharedStorageOskCloudAdapter` (`osk_cloud_sync_service.dart:1026`), a `OskAdminStateService` działa tylko na lokalnych danych demo (`25` kursantów). | Właściciel OSK na laptopie w biurze **nie widzi postępów kursanta** z telefonu w domu — platforma nie może zastąpić e-Kierowcy / Prawko.pl. | `01, 02, 04, 07` |
| **2** | **Bezpieczeństwo kodów i AI** | Klucz `_hmacSecret = 'NJ_OSK_VOUCHER_2026_PL_HMAC_V1'` zaszyty w kliencie (`osk_voucher_service.dart:291, 542`), brak serwerowej blokady 1-razowego użycia kodu oraz brak proxy AI. | Kod PRO można zdekodować z APK/Web JS i używać wielokrotnie; brak zaufania do rygoru czasu nauki art. 23 PoRD przy kontroli Starostwa. | `02, 03, 04` |
| **3** | **Brak prawdziwych PDF A4, RBAC i importu PKK** | Protokoły i Karta Zajęć generują surowy HTML zamiast PDF A4; brak podziału ról Właściciel vs Instruktor; brak masowego importu CSV/PKK; brak szablonów RODO. | Biuro OSK nie wydrukuje gotowego PDF do teczki Starostwa jednym kliknięciem i nie rozdzieli uprawnień instruktorów. | `04, 05, 06, 08` |
| **4** | **Mieszanie B2C i B2B na starcie + Paywall** | Zwykły kursant z App Store widzi od razu banery OSK, Przepustkę do Auta i biurokrację; zbyt wczesna blokada dziennego egzaminu bez wyniku końcowego. | Kursant B2C gubi się w ciągu pierwszych 60 sekund i odinstalowuje aplikację przed zobaczeniem jej wartości. | `09, 12, 13` |
| **5** | **Rozmiar paczki (~25 MB) i media (`seohost.com.pl`)** | `assets/signs_svg/` waży **11 MB** (mimo że UI renderuje `assets/signs_png/` 2,2 MB), baza CSV jest zdublowana (`DANE1.csv` + `pogrupowaneBazy/` ~6,3 MB), a filmy ładują się z jednego hosta bez CDN. | Wolniejsze pobieranie ze sklepu, zbędny rozmiar bundla Web/Mobile i ryzyko zacięć wideo na słabszym LTE. | `10, 11` |
| **6** | **Rezerwy UI/UX, WCAG, Fizyki Apple i SM-2** | Audyt 10 skilli wykazał: kontrast `< 4.5:1`, cele dotyku `< 44 px`, brak `SpringSimulation` i `reduceMotion`, `setState` na ruch w fiszkach, rozjechaną pętlę SM-2 i brak podsumowań w Pułapkach/Powtórkach. | Aplikacja bywa sztywna lub męcząca na telefonie, a pętle powtórek nie domykają błędów kursanta. | `14–28` |

---

## 2. Rekalibracja Modeli (`10 [CARBON]` / `14 [NEON]` / `4 [HYDROGEN]`) i Oszczędność Tokenów

### Mapowanie tagów na parametry `run_workflow` (`agent(model=...)`)
API `run_workflow` przyjmuje wyłącznie `model`: `"inherit"`, `"pro"`, `"flash"`, `"flash_lite"`:
- **`[CARBON]` → `model="pro"`** (lub `"inherit"`, gdy orkiestratorem jest Carbon) — **10 promptów** krytycznych architektonicznie, wieloplikowych lub wymagających bezbłędnej fizyki `SpringSimulation` / SM-2 (`01, 02, 03, 04, 05, 10, 20, 21, 22, 28`).
- **`[NEON]` → `model="flash"`** — **14 promptów** średnio-złożonych i wieloekranowych (`06, 07, 09, 11, 12, 14, 15, 16, 18, 23, 24, 25, 26, 27`). *Świadomie awansowaliśmy tu prompty `14, 15, 16, 18, 23` z Hydrogena na Neona, aby najtańszy model nie popełnił błędów `RenderFlex overflowed`, duplikatów `Hero` tagów ani nie złamał istniejących testów w plikach >2000 linii.*
- **`[HYDROGEN]` → `model="flash_lite"`** — **4 ściśle izolowane prompty** ze wskazaniem dokładnych linii i prostą logiką (`08, 13, 17, 19`).

### 4 Dźwignie Oszczędności Tokenów bez Utraty Jakości
1. **Chirurgiczne zakresy linii:** Każdy prompt wskazuje dokładnie `StartLine..EndLine` w istniejących plikach (redukuje odczyt plików o ~75–80% input tokenów).
2. **Selektywne ładowanie skilli:** Prompty backendowe (`01–12`) mają zakaz czytania skilli UI z `.agents/skills/`; prompty UI/Motion ładują wyłącznie 1–2 wskazane pliki `SKILL.md`.
3. **Celowane testy w pętli:** Prompty `01–27` uruchamiają wyłącznie wskazane 1–3 pliki testowe (`flutter test --no-pub <pliki>`); pełny pakiet wszystkich testów + Web Release + Chrome DevTools wykonuje się raz w `PROMPT 28`.
4. **Auto-Tier Escalation w `/run-workflow`:** Jeśli `flash_lite` (`[HYDROGEN]`) lub `flash` (`[NEON]`) nie przejdzie weryfikacji z powodu błędu kodu/testu (nie limitu 429), orkiestrator czyści zmiany i automatycznie ponawia zadanie na wyższym modelu (`flash_lite -> flash`, `flash -> pro`).

---

## 3. Tablica Postępu — Master-Kolejka Naprawcza (Prompty 01–28)

### BLOK P0: Fundamenty B2B OSK, Firebase, PDF A4 i Bezpieczeństwo
- [x] **PROMPT 01 `[CARBON]`:** Konfiguracja Firebase (`firebase_core`, `firebase_auth`, `cloud_firestore`, `cloud_functions`) i `FirebaseOskCloudBackendAdapter` w `OskCloudSyncService` (hybryda Offline-First + Chmura)
- [x] **PROMPT 02 `[CARBON]`:** Reguły bezpieczeństwa Cloud Firestore (`firestore.rules` przez subagenta `firestore-rules-author`) — izolacja `schoolId`, role RBAC i niezmienne logi czasu nauki art. 23 PoRD
- [x] **PROMPT 03 `[CARBON]`:** Cloud Functions (TypeScript/Node): jednorazowa serwerowa aktywacja voucherów OSK (usunięcie `_hmacSecret` z klienta) oraz proxy Gemini API dla `AiInstructorService`
- [x] **PROMPT 04 `[CARBON]`:** Real-time Panel OSK (`OskAdminStateService` ↔ Firestore) + podział ról RBAC (Właściciel vs Instruktor) + serwerowe znaczniki czasu art. 23 PoRD
- [x] **PROMPT 05 `[CARBON]`:** Prawdziwy generator **PDF A4** (`pdf` + `printing` z polską czcionką `Inter.ttf`) dla Protokołu Egzaminu Wewnętrznego, Karty Zajęć 30h+30h i Teczki Kontrolnej Starostwa
- [x] **PROMPT 06 `[NEON]`:** Masowy import kursantów z pliku CSV / listy numerów PKK w `OskAdminStudentsRosterView` (walidacja 20 cyfr PKK, wykrywanie duplikatów, przypisanie grupy i kodów startowych)
- [x] **PROMPT 07 `[NEON]`:** Wyraźne rozdzielenie trybu „Live Demo (25 kursantów)” od „Produkcyjna Szkoła (Firebase)” w `OskAdminPortalScreen` z bezpiecznym czyszczeniem danych testowych
- [x] **PROMPT 08 `[HYDROGEN]`:** Gotowy pakiet prawny B2B w Panelu OSK (podgląd i eksport PDF Umowy Powierzenia RODO oraz Regulaminu E-learningu OSK dla kursantów)

### BLOK P1: Konwersja B2C, Pierwsze 60 Sekund i Odchudzenie Paczki (-14 MB)
- [x] **PROMPT 09 `[NEON]`:** Rozwidlenie w 1. kroku `OnboardingScreen` (`AppUserJourneyMode`: `selfStudyB2c` vs `oskSchoolStudent`) — czysty ekran główny dla kursanta z App Store bez banerów OSK
- [x] **PROMPT 10 `[CARBON]`:** Odchudzenie paczki o ~14 MB — usunięcie ciężkich 11 MB RLE-SVG z `assets/signs_svg/` (przejście w 100% na `assets/signs_png/` 2,2 MB) i deduplikacja CSV (`pogrupowaneBazy/` z jednego `DANE1.csv`) + aktualizacja testów manifestu
- [x] **PROMPT 11 `[NEON]`:** Warstwa CDN dla mediów pytań (`MediaPreloaderService` / `ExamMediaViewer`: konfiguracja pod Firebase Storage / Cloudflare R2 z fallbackiem, prefetch 3 pytań naprzód i wykorzystanie istniejącego `_MediaShimmerSkeleton`)
- [ ] **PROMPT 12 `[NEON]`:** Przebudowa lejka Freemium i `PaywallScreen` — gwarancja ukończenia 1 pełnego Egzaminu WORD 1:1 (bez zużywania limitu przy wczesnym wyjściu) + miękka karta analizy strat PRO w `ExamResultsScreen`
- [ ] **PROMPT 13 `[HYDROGEN]`:** Stany ładowania bez migających zer (`0%`) i zero CLS w `DashboardScreen`, `kategorie.dart` i `RoadSignsHomeScreen` + puste stany filtrów w `ExamHubScreen` i `SnackBar` dla pustych działów

### BLOK P2: Audyt UI/UX, Kontrast WCAG, Mobile-Native & Anti-Slop
- [ ] **PROMPT 14 `[NEON]`:** Tokeny tekstowe WCAG AA (`>= 4.5:1`) w `AppColors`/`AppColorExtension` (`primaryText`, `successText`, `warningText`, `secondaryText`, `textCaption`) + podniesienie mikro-typografii `< 12 px` do `>= 12 px`
- [ ] **PROMPT 15 `[NEON]`:** Cele dotyku `>= 44×44 px`, odstępy `>= 8 px` między chipami oraz usunięcie podwójnych klikalnych obszarów i zagnieżdżonych `InkWell` na wszystkich głównych ekranach
- [ ] **PROMPT 16 `[NEON]`:** Spójność kart (`craft-floor.md`) — usunięcie zagnieżdżonych kart w `UnifiedHeroNextStepCard` oraz ujednolicenie 3 stylów kart na `ProfileScreen` do jednego `AppCard`
- [ ] **PROMPT 17 `[HYDROGEN]`:** Eliminacja *AI slop* (ikony wektorowe zamiast emoji `🛡️`/`🔥`, usunięcie nadmiaru ALL-CAPS eyebrows i numerków `1/2/3` w Profilu) + pełne `Semantics`
- [ ] **PROMPT 18 `[NEON]`:** `RoadSignsHomeScreen` — przeniesienie wyszukiwarki znaków do wnętrza zakładki `Znaki (418)`, adaptacyjne tła znaków w Dark Mode i natywna fizyka przewijania
- [ ] **PROMPT 19 `[HYDROGEN]`:** Ergonomia strefy kciuka (Thumb Zone) w `DashboardScreen` i `ExamHubScreen` na telefonach

### BLOK P3: Fizyka Ruchu Apple, Gesty 1:1 i Pętle Edukacyjne SM-2
- [ ] **PROMPT 20 `[CARBON]`:** Fizyka sprężynowa `SpringSimulation` + `reduceMotion` w `AppCard` oraz przesuwny wskaźnik przestrzenny („sliding pill”) w `DaylightSegmentedTabs`
- [ ] **PROMPT 21 `[CARBON]`:** Fiszki 1:1 bez `setState` na ruch — `SpringSimulation` swipe z przekazaniem prędkości rzutu (*velocity handoff*), przerywalny obrót 3D `<= 260 ms` i stos kart
- [ ] **PROMPT 22 `[CARBON]`:** Unifikacja pętli SM-2 w `FlashcardsScreen` (`FlashcardProgressStore` ↔ `SpacedRepetitionService`), blokada przedwczesnej oceny przed flipem i progresywny rewers
- [ ] **PROMPT 23 `[NEON]`:** `RoadSignBadge` — opcjonalny `heroTag` do modalu 1:1, press feedback `scale(0.96)`, `InteractiveViewer` (zoom 1×–3×) i pionowy gest `swipe-to-dismiss`
- [ ] **PROMPT 24 `[NEON]`:** `QuestionScreen` — pełne wsparcie `reduceMotion` w `PageView`/pasku postępu, płynne wejście sekcji po odpowiedzi oraz animowany `PjmPipOverlay`
- [ ] **PROMPT 25 `[NEON]`:** `ExamQuestionScreen` — eliminacja mignięcia wideo przy `_isExitingQuestion`, wyłączenie pulsowania przy `reduceMotion` i naprawa `TweenAnimationBuilder` na pasku czasu
- [ ] **PROMPT 26 `[NEON]`:** `OskLecturePlayerScreen` — kierunkowe przejścia slajdów (`180 ms`), redukcja obciążenia poznawczego na mobile i zapis pierwszej próby z `inlineCheck`
- [ ] **PROMPT 27 `[NEON]`:** Pętle treningowe w `Top 100 Pułapek`, `ReviewCenterScreen` (SM-2 + podsumowania sesji + filtr `Nieopanowane` + dynamiczne `2/3 pkt`) oraz blokada Etapu 4 i zwinięcie narzędzi w `OskCourseRoadmapScreen`
- [ ] **PROMPT 28 `[CARBON]`:** 🏆 Końcowa Certyfikacja Produkcyjna B2C + B2B + 10 Skilli — `flutter analyze` (0 błędów), 100% testów, audyt Chrome DevTools Web (`375×812` & `1440×900`, Light & Dark) i `flutter build web --release`

---

## 4. Szczegółowe Specyfikacje Promptów (01–28)

---

### PROMPT 01 `[CARBON]`: Konfiguracja Firebase i `FirebaseOskCloudBackendAdapter` w `OskCloudSyncService`
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[CARBON]`** → `model="pro"` (lub `"inherit"`). Wymaga bezbłędnej architektury adapterów Firebase z bezpiecznym fallbackiem w środowisku testów bez natywnych plików konfiguracyjnych.
- **Wymagane Skille do przeczytania:** Brak — zadanie czysto backendowe/serwisowe, NIE czytaj skilli UI dla oszczędności tokenów.
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `pubspec.yaml` (L1–108)
  - `lib/main.dart` (L1–120)
  - `lib/features/osk/services/osk_cloud_sync_service.dart`: `OskProgressMerger` (L340–540), `OskPendingSyncItem` (L543–625), `OskCloudBackendAdapter` + `RestJsonOskCloudBackendAdapter` (L628–845), `LocalSharedStorageOskCloudAdapter` (L848–1010), `OskCloudSyncService` (L1015–1193).
  - `test/features/osk/osk_cloud_sync_merger_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. Dodaj do `pubspec.yaml` (`dependencies`): `firebase_core`, `firebase_auth`, `cloud_firestore`, `cloud_functions` (w kompatybilnych wersjach z aktualnym SDK Dart `^3.6.0-127.0.dev`; uruchom `flutter pub get`).
  2. Utwórz `lib/core/services/firebase_bootstrap.dart` z fasadą `FirebaseBootstrap`:
     - `static bool get isAvailable => Firebase.apps.isNotEmpty;`
     - `static Future<bool> ensureInitializedSafe()` opakowującą `Firebase.initializeApp()` w `try { ... return true; } catch (_) { return false; }`.
     - Podłącz `await FirebaseBootstrap.ensureInitializedSafe()` w `lib/main.dart` przed `runApp(...)`, aby aplikacja nigdy nie crashowała w testach widżetowych ani przed wgraniem `google-services.json` / `GoogleService-Info.plist`.
  3. Utwórz `lib/features/osk/services/firebase_osk_cloud_backend_adapter.dart` z klasą `FirebaseOskCloudBackendAdapter implements OskCloudBackendAdapter`:
     - Konstruktor przyjmuje opcjonalne `FirebaseFirestore? firestore`, `FirebaseAuth? auth` (wstrzykiwalne do testów lub mocków).
     - Dokument snapshotu: `schools/{schoolId}/students/{studentUid}/progress/snapshot` (oraz opcjonalny fallback anonimowego logowania `auth.signInAnonymously()` tylko gdy użytkownik nie jest zalogowany, z pełnym `try/catch`).
     - Pobieranie zdalnego snapshotu + scalanie bezstratne za pomocą istniejącego `OskProgressMerger.merge(...)` przed zapisem w `SetOptions(merge: true)` i `FieldValue.serverTimestamp()`.
  4. W `OskCloudSyncService` (`lib/features/osk/services/osk_cloud_sync_service.dart:1026`):
     - Jeśli w konstruktorze nie wstrzyknięto adaptera, sprawdź `FirebaseBootstrap.isAvailable`: gdy `true`, użyj `FirebaseOskCloudBackendAdapter()`, w przeciwnym razie `LocalSharedStorageOskCloudAdapter()`.
     - W razie wyjątku sieciowego (`FirebaseException` / `SocketException`) podczas syncu zachowaj wpisy w `pendingSyncQueue` bez utraty danych.
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ twardego wywołania `Firebase.initializeApp()` bez `try/catch` (zepsuje wszystkie testy jednostkowe/widżetowe!).
  - ZAKAZ używania `dart:io` bezpośrednio w `lib/` (łamałoby kompilację Flutter Web).
  - ZAKAZ usuwania `LocalSharedStorageOskCloudAdapter` ani zmiany sygnatur `OskProgressMerger` używanych w `osk_cloud_sync_merger_test.dart`.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Dopisz w `test/features/osk/osk_cloud_sync_merger_test.dart` test weryfikujący: (a) bezpieczny fallback gdy `FirebaseBootstrap.isAvailable == false`, (b) utrzymanie kolejki `pendingSyncQueue` przy błędzie adaptera chmurowego.
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/osk/osk_cloud_sync_merger_test.dart`

---

### PROMPT 02 `[CARBON]`: Reguły bezpieczeństwa Cloud Firestore (`firestore.rules`) — izolacja `schoolId`, RBAC i logi art. 23 PoRD
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[CARBON]`** → `model="pro"` (lub `"inherit"`). **OBOWIĄZKOWO deleguj samo pisanie `firestore.rules` do specjalistycznego subagenta `firestore-rules-author`!**
- **Wymagane Skille do przeczytania:** Brak skilli UI. Subagent `firestore-rules-author` ma własny system prompt i zasady audytu reguł.
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - Sprawdź istnienie `firebase.json` w katalogu głównym.
  - `lib/features/osk/services/osk_cloud_sync_service.dart` (L543–625 — struktura payloadu)
  - `lib/features/osk_admin/services/osk_admin_state_service.dart` (L72–330 — pola `OskAdminStudentRecord` i `OskAdminSchoolProfile`)
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. Utwórz dokument `docs/FIRESTORE_SCHEMA.md` definiujący dokładną strukturę kolekcji:
     - `schools/{schoolId}` (dane szkoły, branding, NIP, plan B2B)
     - `schools/{schoolId}/members/{uid}` (`role: 'owner' | 'instructor' | 'student'`, `assignedInstructorId?`, `active: bool`)
     - `schools/{schoolId}/students/{studentId}` (`pkkNumber`, `assignedInstructorId`, `licenseCategory`, `examReadiness`)
     - `schools/{schoolId}/students/{studentId}/progress/snapshot`
     - `schools/{schoolId}/vouchers/{voucherId}` (`codeHash`, `status: 'unused' | 'redeemed' | 'revoked'`, `redeemedByUid`, `redeemedAt`)
     - `schools/{schoolId}/study_logs/{logId}` (`studentUid`, `moduleId`, `activeSeconds`, `recordedAt: timestamp`)
     - `schools/{schoolId}/protocols/{protocolId}` (`studentId`, `score`, `sha256`, `createdAt`)
  2. **Wywołaj subagenta `firestore-rules-author`** z kompletną specyfikacją zapisu `firestore.rules`:
     - Pomocnicze funkcje `isAuthenticated()`, `memberRole(schoolId)`, `isOwner(schoolId)`, `isInstructor(schoolId)`, `isStudent(schoolId)`.
     - **Izolacja między szkołami:** zero odczytu/zapisu między różnymi `schoolId`.
     - **Kursant (`student`):** `read` własnego profilu i postępu (`studentId == request.auth.uid`); `create` w `study_logs` TYLKO gdy `request.resource.data.recordedAt == request.time`, `activeSeconds > 0 && activeSeconds <= 120` oraz `update/delete` ZABRONIONE (niezmienny dziennik czasu art. 23 PoRD!).
     - **Instruktor (`instructor`):** `read/write` wyłącznie dla przypisanych kursantów (`resource.data.assignedInstructorId == request.auth.uid`), odczyt/zapis grafiku i protokołów; brak dostępu do `vouchers` oraz ustawień rozliczeniowych `schools/{schoolId}`.
     - **Właściciel (`owner`):** pełne zarządzanie `schools/{schoolId}`, `members`, `students`, odczyt `vouchers` (zapis/aktywacja `vouchers` ZABLOKOWANE z klienta — wyłącznie przez Admin SDK w Cloud Functions!).
     - Walidacja typów (`is string`, `is int`, `hasOnly(...)` na polach tworzonych dokumentów).
  3. Utwórz lub zaktualizuj `firebase.json` w rootcie projektu ze wskazaniem `"firestore": { "rules": "firestore.rules" }`.
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ pisania `firestore.rules` bezpośrednio przez agenta głównego — użyj `invoke_subagent(TypeName="firestore-rules-author", ...)`.
  - ZAKAZ reguł typu `allow read, write: if request.auth != null;` lub `if true;`.
  - ZAKAZ umożliwienia klientowi zmiany własnej roli w `members/{uid}` ani modyfikacji `study_logs` z datą wsteczną.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Jeśli zainstalowane jest `firebase-tools`, zweryfikuj składnię lub sprawdź reguły statycznie; uruchom `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`.

---

### PROMPT 03 `[CARBON]`: Cloud Functions — jednorazowe vouchery OSK i proxy Gemini API dla AI Instruktora
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[CARBON]`** → `model="pro"` (lub `"inherit"`). Logika transakcyjna po stronie serwera i usunięcie zaszytego sekretu z klienta.
- **Wymagane Skille do przeczytania:** Brak skilli UI.
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/osk/services/osk_voucher_service.dart` (L1–330, L520–620)
  - `lib/features/ai_instructor/services/ai_instructor_service.dart` (L1–66, L554–720)
  - `test/features/osk/osk_voucher_redeem_test.dart`
  - `test/features/ai_instructor/offline_word_knowledge_audit_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. Utwórz backend `functions/` (`functions/package.json`, `functions/tsconfig.json`, `functions/src/index.ts` z `firebase-functions/v2` i `firebase-admin`):
     - `redeemOskVoucher` (`onCall`): w `db.runTransaction(...)` weryfikuje `request.auth?.uid`, normalizuje i hashuje kod SHA-256, szuka w `collectionGroup('vouchers')` po `codeHash`, sprawdza `status === 'unused'` oraz termin ważności, aktualizuje na `status: 'redeemed'`, `redeemedByUid`, `redeemedAt: FieldValue.serverTimestamp()`, tworzy/aktualizuje dokument w `schools/{schoolId}/members/{uid}` i zwraca `{ schoolId, schoolName, licenseCategory, expiresAtIso }`.
     - `askAiInstructor` (`onCall` z `secrets: [geminiApiKey]`, gdzie `defineSecret('GEMINI_API_KEY')`): wymaga `request.auth`, sprawdza dzienny rate-limit użytkownika w Firestore (`ai_rate_limits/{uid}` — np. 40 zapytań/dzień), waliduje długość promptu (`<= 2000` znaków) i wywołuje Gemini REST API po stronie serwera.
  2. W `lib/features/osk/services/osk_voucher_service.dart`:
     - **USUŃ** produkcyjną zależność od zaszytego `_hmacSecret = 'NJ_OSK_VOUCHER_2026_PL_HMAC_V1'` (przenieś logikę demo do jawnie nazwanej klasy/metody testowej `@visibleForTesting` / `LocalDemoOskVoucherCloudAdapter` oznaczonej wyraźnie jako tryb offline/testowy bez gwarancji kryptograficznych).
     - Dodaj `FirebaseFunctionsOskVoucherCloudAdapter implements OskVoucherCloudAdapter` wywołującą `FirebaseFunctions.instance.httpsCallable('redeemOskVoucher')` gdy `FirebaseBootstrap.isAvailable`, z czytelnym mapowaniem błędów (`already-exists`, `not-found`, `failed-precondition`, `unauthenticated`).
  3. W `lib/features/ai_instructor/services/ai_instructor_service.dart`:
     - Dodaj klasę `CloudProxyAiInstructorService implements AiInstructorService` wywołującą `askAiInstructor` z automatycznym fallbackiem do `OfflineRuleBasedAiInstructorService`, gdy Firebase jest niedostępny lub użytkownik jest offline.
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ zostawiania w kodzie produkcyjnym klienta tajnych kluczy HMAC / API Key Gemini.
  - ZAKAZ nieobsłużonych wyjątków przy braku sieci — musi działać fallback offline z komunikatem bez crasha.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Sprawdź kompilację TypeScript w `functions/` jeśli `npm`/`tsc` jest dostępne (bez blokowania jeśli brak `node_modules`, opisz w raporcie) oraz dopisz w `test/features/osk/osk_voucher_redeem_test.dart` test wstrzykniętego mocka `OskVoucherCloudAdapter` zwracającego błędy `already-used` i sukces.
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/osk/osk_voucher_redeem_test.dart test/features/ai_instructor/offline_word_knowledge_audit_test.dart`

---

### PROMPT 04 `[CARBON]`: Real-time Panel OSK, podział ról RBAC i serwerowy zegar art. 23 PoRD
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[CARBON]`** → `model="pro"` (lub `"inherit"`). Złożony stan `OskAdminStateService` (2137 linii) i bezpieczeństwo czasu nauki PoRD.
- **Wymagane Skille do przeczytania:** Brak skilli UI.
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/osk_admin/services/osk_admin_state_service.dart` (L12–130, L582–790, L1532–1620)
  - `lib/features/osk_admin/presentation/osk_admin_portal_screen.dart` (L25–150, L857–950, L1325–1450)
  - `lib/features/osk/services/osk_study_timer_service.dart` (L33–260)
  - `test/features/osk_admin/osk_admin_portal_screen_test.dart` & `test/features/osk/osk_study_timer_service_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. W `osk_admin_state_service.dart` zdefiniuj `enum OskStaffRole { owner, instructor }` oraz `String? currentInstructorId` w `OskAdminState`:
     - Gdy `currentRole == OskStaffRole.instructor`, przefiltruj widoczną listę kursantów do przypisanych (`assignedInstructorId == currentInstructorId`) oraz zdefiniuj metodę `bool canAccessTab(OskAdminTab tab)`: dla `instructor` zablokuj/ukryj zakładki generatora voucherów, analityki finansowej i ustawień co-brandingu/B2B szkoły.
  2. Dodaj abstrakcyjny interfejs `OskAdminRemoteAdapter` + implementację `FirestoreOskAdminRemoteAdapter` (używaną gdy `FirebaseBootstrap.isAvailable` i wyłączony jest tryb demo):
     - `Stream<List<OskAdminStudentRecord>> watchSchoolStudents(String schoolId)`
     - `Future<void> assignHomeworkRemote(...)`
     - `Future<void> signPracticalLessonRemote(...)`
     - Podłącz `StreamSubscription` z poprawnym `dispose()` w `OskAdminStateService`.
  3. W `osk_admin_portal_screen.dart` dodaj przełącznik roli (dla testów/logowania) oraz respektowanie `canAccessTab(tab)` w `_OskAdminTabBar` i widoku treści.
  4. W `OskStudyTimerService` (`lib/features/osk/services/osk_study_timer_service.dart`):
     - Dodaj buforowany rejestr interwałów nauki (`StudyTimeIntervalRecord`: `moduleId`, `slideIndex`, `activeSeconds`, `monotonicElapsedMs`), wysyłany co `60 s` lub przy zmianie slajdu do `OskCloudSyncService` z użyciem `FieldValue.serverTimestamp()` po stronie Firestore.
     - Zabezpiecz licznik przed manipulacją zegarem systemowym: mierz przyrosty wyłącznie przez `Stopwatch` (zegar monotoniczny) w `tick(...)`, odrzucając skoki `DateTime.now()` > 120 s bez aktywności.
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ używania `DateTime.now().difference(...)` jako jedynego źródła naliczania minut nauki w `OskStudyTimerService` (łatwe do oszukania przestawieniem zegara telefonu).
  - ZAKAZ wycieku subskrypcji `StreamSubscription` bez anulowania w `dispose()`.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Dopisz testy: (a) RBAC w `osk_admin_portal_screen_test.dart` (rola `instructor` nie widzi zakładek właścicielskich i widzi tylko swoich kursantów), (b) odporność zegara monotonicznego w `osk_study_timer_service_test.dart`.
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/osk_admin/osk_admin_portal_screen_test.dart test/features/osk/osk_study_timer_service_test.dart`

---

### PROMPT 05 `[CARBON]`: Prawdziwy generator PDF A4 z polskimi znakami (`Inter.ttf`) dla Starostwa i biura OSK
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[CARBON]`** → `model="pro"` (lub `"inherit"`). Binarny silnik wielostronicowych dokumentów PDF A4 z fontem TTF i sumą SHA-256.
- **Wymagane Skille do przeczytania:** Brak skilli UI.
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `pubspec.yaml` (L1–108 — zauważ, że `assets/Inter.ttf` już istnieje!)
  - `lib/features/osk/services/osk_exam_protocol_generator.dart` (L69–260)
  - `lib/features/osk/presentation/osk_student_training_card_screen.dart` (L1–160)
  - `lib/features/osk_admin/services/osk_starostwo_audit_export_service.dart` (L1–180)
  - `test/features/osk/osk_exam_protocol_test.dart`, `test/features/osk/osk_student_training_card_test.dart`, `test/features/osk_admin/osk_starostwo_audit_export_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. Dodaj do `pubspec.yaml` pakiety `pdf` oraz `printing` (uruchom `flutter pub get`).
  2. Utwórz `lib/features/osk/services/osk_pdf_document_generator.dart` z klasą `OskPdfDocumentGenerator`:
     - Ładuje `assets/Inter.ttf` przez `rootBundle.load('assets/Inter.ttf')` i buduje `pw.Font.ttf(byteData)` z cache'em, aby polskie znaki `ą ć ę ł ń ó ś ź ż Ą Ć Ę Ł Ń Ó Ś Ź Ż` renderowały się w 100% bez kwadratów `□`. (W testach jednostkowych bez assetów zapewnij opcjonalny wstrzykiwalny `pw.Font?` lub bezpieczne ładowanie).
     - Metody zwracające `Future<Uint8List>` (prawdziwy binarny PDF zaczynający się od `%PDF-`):
       - `generateExamProtocolPdf(OskExamProtocolDocument doc)` — nagłówek szkoły OSK (nazwa, nr ewidencyjny, adres), dane kursanta + 20-cyfrowy PKK, wynik `XX / 74 pkt`, tabela wszystkich 32 pytań, klauzula zgodności PoRD, stopka z sumą SHA-256 i ramką podpisu/pieczątki.
       - `generateTrainingCardPdf(...)` — Karta Przeprowadzonych Zajęć (30h teorii z datami + 30h jazd praktycznych + RKO + podpis instruktora).
       - `generateStarostwoAuditPackPdf(...)` — wielostronicowa Teczka Kontrolna Starostwa (strona tytułowa + rejestr kursantów + podsumowanie protokołów).
  3. Podepnij przyciski `Drukuj / Zapisz PDF A4` (`Printing.layoutPdf` / `Printing.sharePdf`) w `osk_student_training_card_screen.dart` oraz widokach protokołów/audytu, **zachowując** istniejące metody HTML w `OskExamProtocolGenerator` dla kompatybilności dotychczasowych testów.
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ generowania PDF bez osadzenia czcionki `Inter.ttf` (domyślna czcionka `Helvetica` w paczce `pdf` psuje polskie znaki `ąćęłńóśźż`!).
  - ZAKAZ usuwania istniejących metod generujących HTML, na których opierają się testy.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Dopisz w `test/features/osk/osk_exam_protocol_test.dart` test sprawdzający, że wygenerowany `Uint8List` zaczyna się od bajtów `%PDF-` (`[0x25, 0x50, 0x44, 0x46, 0x2D]`) i ma rozmiar > 1024 B.
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/osk/osk_exam_protocol_test.dart test/features/osk/osk_student_training_card_test.dart test/features/osk_admin/osk_starostwo_audit_export_test.dart`

---

### PROMPT 06 `[NEON]`: Masowy import kursantów CSV / PKK w `OskAdminStudentsRosterView`
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`. Logika parsowania CSV/TSV + modal podglądu z walidacją.
- **Wymagane Skille do przeczytania:** Brak (użyj istniejących komponentów Daylight Precision `AppCard`, `FilledButton`, `TextField`).
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/osk_admin/presentation/views/osk_admin_students_roster_view.dart` (L28–160, L1098–1323)
  - `lib/features/osk_admin/services/osk_admin_state_service.dart` (L72–170 — `OskAdminStudentRecord` i dodawanie kursanta)
  - `test/features/osk_admin/osk_admin_students_roster_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. Utwórz `lib/features/osk_admin/services/osk_admin_bulk_import_service.dart`:
     - Klasy `BulkStudentImportRow`, `BulkStudentImportReport` (`validRows`, `invalidRows`, `duplicatePkkRows`).
     - Parser oparty o `package:csv` obsługujący separator `;`, `,` oraz `\t` (wklejanie prosto z Excela/OSK-a!), mapujący kolumny (`Imię i Nazwisko`, `PKK`, `Kategoria`, `Kontakt`, `Grupa`).
     - Ścisła walidacja PKK: dokładnie 20 cyfr `RegExp(r'^\d{20}$')` po usunięciu spacji/myślników, wykrywanie duplikatów względem obecnej listy w `OskAdminState` oraz wewnątrz samego pliku.
  2. W `OskAdminStudentsRosterView` dodaj przycisk `Importuj CSV / PKK` (`Key('osk_admin_bulk_import_button')`) obok dodawania pojedynczego kursanta:
     - Otwiera modal pozwalający wkleić tabelę z Excela lub wybrać plik `.csv` (`file_picker`), wyświetla podsumowanie (zielone poprawne vs czerwone błędne z powodem błędu), wybór docelowej grupy i opcję automatycznego wygenerowania kodów voucherów dla zaimportowanych kursantów.
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ użycia `dart:io` `File` do odczytu wybranego pliku (na Web/mobile `file_picker` zwraca `PlatformFile.bytes` z `withData: true`).
  - ZAKAZ cichego importowania błędnych/duplikatowych numerów PKK.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Dopisz testy jednostkowe i widżetowe w `test/features/osk_admin/osk_admin_students_roster_test.dart` (poprawny CSV, błędny 19-cyfrowy PKK, duplikat PKK).
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/osk_admin/osk_admin_students_roster_test.dart`

---

### PROMPT 07 `[NEON]`: Rozdzielenie trybu „Live Demo (25 kursantów)” od „Produkcyjna Szkoła (Firebase)” w Panelu OSK
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`.
- **Wymagane Skille do przeczytania:** Brak.
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/osk_admin/services/osk_admin_state_service.dart` (L582–780, L1532–1620)
  - `lib/features/osk_admin/presentation/osk_admin_portal_screen.dart` (L857–1020)
  - `test/features/osk_admin/osk_admin_portal_screen_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. W `OskAdminState` dodaj `final bool isDemoSession` (domyślnie `true` tylko gdy ładowany jest preset demonstracyjny) oraz metodę `switchToLiveProductionSchool({required String schoolName, required String nip, required String registryNumber})` w `OskAdminStateService`.
  2. Przejście na tryb produkcyjny czyści fikcyjną listę 25 kursantów, fikcyjne vouchery i statystyki demo (`students: []`), zapisuje flagę `isDemoSession = false` w `SharedPreferences` i przełącza na dane z Firestore (lub czystą bazę startową szkoły).
  3. W `OskAdminPortalScreen` (nad obszarem roboczym, gdy `state.isDemoSession == true`) wyświetl wyraźny, czytelny baner ostrzegawczy `TRYB PREZENTACYJNY (25 fikcyjnych kursantów)` (`Key('osk_admin_demo_banner')`) z przyciskiem `Przejdź na czystą bazę mojej szkoły` oraz możliwością jednorazowego powrotu do podglądu demo w ustawieniach.
  4. Zablokuj lub oznacz wyraźnym watermarkiem `DEMO — NIE DO PRZEDŁOŻENIA W STAROSTWIE` eksporty Teczki Kontrolnej generowane w `isDemoSession`.
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ przełączania do pustej bazy bez zapisania stanu w `SharedPreferences` (po odświeżeniu strony nie mogą wrócić fikcyjni kursanci!).
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Dopisz w `test/features/osk_admin/osk_admin_portal_screen_test.dart` test przejścia z `isDemoSession == true` (25 kursantów) na produkcyjną szkołę (`0` kursantów, brak banera demo).
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/osk_admin/osk_admin_portal_screen_test.dart`

---

### PROMPT 08 `[HYDROGEN]`: Dokumentacja prawna B2B w Panelu OSK (Umowa Powierzenia RODO + Regulamin OSK)
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[HYDROGEN]`** → `model="flash_lite"`. Ściśle izolowane zadanie: 1 nowy serwis szablonów + 1 karta w istniejącym widoku.
- **Wymagane Skille do przeczytania:** Brak.
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/osk_admin/presentation/views/osk_admin_audit_docs_view.dart` (L1–160, L720–802)
  - `lib/features/osk/services/osk_pdf_document_generator.dart` (tylko sygnatury z L1–60 jeśli utworzony w Prompt 05)
  - `test/features/osk_admin/osk_starostwo_audit_export_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. Utwórz `lib/features/osk_admin/services/osk_b2b_legal_templates_service.dart` z klasą `OskB2bLegalTemplatesService`:
     - `String buildRodoDpaHtml({required String schoolName, required String nip, required String address})` — kompletny, merytorycznie poprawny wzór Umowy Powierzenia Przetwarzania Danych Osobowych zgodny z **art. 28 RODO** (zakres danych: imię, nazwisko, numer PKK, postępy e-learningu PoRD, logi czasu nauki art. 23 PoRD).
     - `String buildOskElearningRegulationsHtml({required String schoolName, required String address})` — wzór Regulaminu Szkolenia E-learningowego OSK dla kursantów (wymagania techniczne, zasady zaliczania 30h teorii i egzaminu wewnętrznego).
  2. W `OskAdminAuditDocsView` dodaj sekcję/kartę `Dokumenty RODO i Umowy OSK` (`Key('osk_admin_b2b_legal_card')`) z przyciskami `Podgląd Umowy RODO (art. 28)` i `Podgląd Regulaminu OSK` otwierającymi `_AuditHtmlPreviewDialog` oraz opcją zapisu/wydruku PDF przez `Printing`.
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ używania placeholderów typu `Lorem ipsum` lub `[TU WPISZ TREŚĆ]`. Tekst musi podstawiać dane z profilu szkoły (a gdy brak NIP/adresu — czytelne pola do ręcznego uzupełnienia `........................`).
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Dopisz w `test/features/osk_admin/osk_starostwo_audit_export_test.dart` test weryfikujący podstawienie nazwy szkoły i NIP w `buildRodoDpaHtml` oraz obecność artykułu 28 RODO.
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/osk_admin/osk_starostwo_audit_export_test.dart`

---

### PROMPT 09 `[NEON]`: Rozwidlenie B2C vs B2B OSK w 1. kroku `OnboardingScreen` i czysty Dashboard B2C
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`. Dotyka `AppSettingsState`, `OnboardingScreen` i `DashboardScreen`.
- **Wymagane Skille do przeczytania:** `.agents/skills/frontend-design/SKILL.md` (opcjonalnie przy projektowaniu 2 kart wyboru w Onboardingu).
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/core/providers/app_settings_models.dart` (L1–220)
  - `lib/core/providers/app_settings_provider.dart` (L1–160)
  - `lib/features/onboarding/onboarding_screen.dart` (L25–380)
  - `lib/features/dashboard/dashboard_screen.dart` (L350–620 — gdzie renderuje się `MobileOskCourseBanner` / `CompactOskStatusStrip` / `OskPassCard`)
  - `test/features/dashboard/unified_hero_dashboard_test.dart` & `test/core/providers/app_settings_provider_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. W `app_settings_models.dart` dodaj `enum AppUserJourneyMode { selfStudyB2c, oskSchoolStudent }` oraz pole `userJourneyMode` w `AppSettingsState` (domyślnie `AppUserJourneyMode.selfStudyB2c`), z zapisem/odczytem w `AppSettingsNotifier` (`SharedPreferences` klucz `app_user_journey_mode_v1`).
  2. W 1. kroku `OnboardingScreen` (`_StepLanguageAndLicense` lub nowy dedykowany krok na początku) dodaj 2 wyraźne karty wyboru (min. wysokość dotykowa `>= 64 px`, obsługiwane w `ThemeMode.light` i `ThemeMode.dark`):
     - `Uczę się samodzielnie (Egzamin WORD)` (`Key('onboarding_mode_b2c')`)
     - `Mam kod ze szkoły jazdy OSK` (`Key('onboarding_mode_osk')`) — po wyborze pozwala od razu wpisać kod OSK (otwierając `OskVoucherRedeemSheet`) lub przejść dalej z trybem `oskSchoolStudent`.
  3. Na `DashboardScreen`: gdy `userJourneyMode == AppUserJourneyMode.selfStudyB2c` ORAZ użytkownik nie ma aktywnego vouchera OSK (`!subState.hasOskVoucher`), **ukryj** biurokratyczne banery OSK (`CompactOskStatusStrip`, `MobileOskCourseBanner`, `OskPassCard`) na głównym Dashboardzie. Dyskretne wejście do wpisania kodu OSK zawsze pozostaje na `ProfileScreen` (`_StudentOskFolderCard`).
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - **UWAGA NA TESTY:** Sprawdź przed edycją `test/features/dashboard/unified_hero_dashboard_test.dart` i `test/features/dashboard/desktop_dashboard_bento_test.dart` — jeśli któryś test oczekuje `dashboard_osk_voucher_button` domyślnie, ustaw w teście `oskSchoolStudent` albo zaktualizuj asercję świadomie!
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Dopisz testy w `app_settings_provider_test.dart` (trwałość `AppUserJourneyMode`) i `unified_hero_dashboard_test.dart` (ukrycie banerów OSK w trybie `selfStudyB2c` oraz ich widoczność w `oskSchoolStudent`).
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/dashboard/unified_hero_dashboard_test.dart test/core/providers/app_settings_provider_test.dart`

---

### PROMPT 10 `[CARBON]`: Odchudzenie paczki aplikacji o ~14 MB (usunięcie 11 MB RLE-SVG i duplikatów CSV)
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[CARBON]`** → `model="pro"` (lub `"inherit"`). Wymaga chirurgicznej synchronizacji `pubspec.yaml`, `QuestionRepository`, `RoadSignModel` i kilku kluczowych testów audytowych bazy!
- **Wymagane Skille do przeczytania:** Brak skilli UI.
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `pubspec.yaml` (L50–108 — sekcja `assets:`)
  - `lib/data/repositories/question_repository.dart` (L118–175, L350–419)
  - `tool/rebuild_thematic_csvs.dart` (L5–28 — `canonicalThematicCategories`)
  - `lib/data/models/road_sign_model.dart` (L1–143)
  - `lib/features/signs/widgets/road_sign_badge.dart` (L19–250 — sprawdzenie czy nadal czyta `assets/signs_svg/`!)
  - `test/core/asset_bundle_manifest_test.dart`, `test/features/signs/official_svg_assets_test.dart`, `test/features/signs/road_signs_database_audit_test.dart`, `test/data/questions_legal_and_linguistic_audit_test.dart`, `test/data/thematic_csv_sync_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. **Znaki drogowe (`-11 MB`):**
     - Zweryfikuj w `RoadSignBadge` i `RoadSignModel`, że grafika znaków ładuje `assets/signs_png/{code}.png` (2,2 MB) z fallbackiem na `PolishOfficialSignCanvas` — usuń odwołania do `assets/signs_svg/*.svg`.
     - Usuń `assets/signs_svg/` z `pubspec.yaml` (lub przenieś katalog `assets/signs_svg/*.svg` do `tool/archive_signs_svg/` poza bundlem Fluttera, zostawiając wyłącznie `assets/signs_png/` i `assets/road_signs_pl.json`).
     - Zaktualizuj `official_svg_assets_test.dart`, `road_signs_database_audit_test.dart` i `asset_bundle_manifest_test.dart`, aby weryfikowały obecność 418 plików PNG w `assets/signs_png/` oraz brak ciężkich plików w bundlu.
  2. **Deduplikacja CSV (`-3,2 MB`):**
     - W `QuestionRepository._loadAndParseAssets()` (`L146`): ładuj **tylko** `assets/DANE1.csv` zamiast 23 osobnych plików!
     - W `_parseDatabaseInIsolate(String mainCsv, [List<String>? thematicCsvs])`: jeśli `thematicCsvs` jest `null` lub puste, grupuj pytania do mapy `byCategory[0..21]` i `byCategoryAndLicense` bezpośrednio na podstawie znormalizowanej kolumny `thematicCategory` względem kanonicznej listy 22 działów (`canonicalThematicCategories`). **Zachowaj parametr `thematicCsvs` jako opcjonalny** w `@visibleForTesting initializeFromCsvStrings`, aby istniejące testy jednostkowe podające własne stringi CSV nadal kompilowały się bez zmian!
     - Usuń `assets/pogrupowaneBazy/` z `pubspec.yaml` (pliki na dysku możesz zarchiwizować lub zostawić poza `pubspec.yaml` w `tool/archive_pogrupowaneBazy/` jeśli testy `thematic_csv_sync_test.dart` ich potrzebują, albo zaktualizuj ten test pod `DANE1.csv`).
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ utraty choćby 1 z 3549 pytań lub zmiany kolejności 22 działów tematycznych (`0..21`)!
  - ZAKAZ złamania testu `questions_legal_and_linguistic_audit_test.dart` (który sprawdza 3549 pytań i znaki).
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/core/asset_bundle_manifest_test.dart test/features/signs/official_svg_assets_test.dart test/features/signs/road_signs_database_audit_test.dart test/data/questions_legal_and_linguistic_audit_test.dart test/data/thematic_csv_sync_test.dart`

---

### PROMPT 11 `[NEON]`: Warstwa CDN mediów pytań (Firebase Storage / R2), prefetch 3 pytań i shimmer ładowania
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`. Konfiguracja `MediaCdnConfig`, automatyczny fallback mirroru i prefetch `currentIndex + 1..3`.
- **Wymagane Skille do przeczytania:** Brak (użyj istniejącego `_MediaShimmerSkeleton` w `exam_media_viewer.dart:1651`).
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/core/services/media_preloader_service.dart` (L1–220)
  - `lib/shared/widgets/exam_media_viewer.dart` (L40–180, L1645–1760 — istniejący `_MediaShimmerSkeleton` i `_MediaRetryLoadingView`)
  - `lib/features/learning/question_screen.dart` (L700–770 — miejsce zmiany indeksu pytania)
  - `lib/features/exam/exam_question_screen.dart` (L640–720)
  - `test/features/exam/exam_media_preloader_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. Utwórz w `lib/core/services/media_preloader_service.dart` klasę konfiguracyjną `MediaCdnConfig`:
     - `static const String primaryCdnBaseUrl = String.fromEnvironment('MEDIA_CDN_URL', defaultValue: 'https://srv75229.seohost.com.pl/');`
     - `static const String fallbackCdnBaseUrl = String.fromEnvironment('MEDIA_FALLBACK_URL', defaultValue: 'https://srv75229.seohost.com.pl/');`
     - Metody `resolvePrimaryMediaUrl(String filename)` i `resolveFallbackMediaUrl(String filename)` czyszczące podwójne ukośniki.
  2. W `MediaPreloaderService` i `ExamMediaViewer`:
     - W razie błędu HTTP `>= 400` lub timeoutu przy ładowaniu z `primaryCdnBaseUrl`, automatycznie spróbuj raz z `fallbackCdnBaseUrl` zanim wyświetlisz `_MediaRetryLoadingView` z przyciskiem `Ponów ładowanie`.
     - Podczas buforowania wideo/zdjęcia wyświetl istniejący `_MediaShimmerSkeleton` (nie twórz duplikatu!), szanując `MediaQuery.disableAnimationsOf(context)`.
     - Dodaj `prefetchWindow({required List<QuestionModel> questions, required int currentIndex, int ahead = 3})` wywoływany przy starcie i przy każdej zmianie indeksu pytania w `QuestionScreen` oraz `ExamQuestionScreen`.
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ tworzenia nowej klasy shimmera — reużyj istniejący `_MediaShimmerSkeleton` z `exam_media_viewer.dart:1651`.
  - ZAKAZ twardego blokowania UI czekaniem na prefetch — `unawaited(...)` z obsługą błędów.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Dopisz w `test/features/exam/exam_media_preloader_test.dart` test budowania URL `MediaCdnConfig` oraz deduplikacji prefetchu dla `currentIndex + 1..3`.
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/exam/exam_media_preloader_test.dart`

---

### PROMPT 12 `[NEON]`: Przebudowa lejka Freemium i `PaywallScreen` — gwarancja ukończenia 1 pełnego Egzaminu WORD + miękka karta PRO po wyniku
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`. Zmiany w `SubscriptionService`, `ExamQuestionScreen`/`ExamResultsScreen` i `PaywallScreen`.
- **Wymagane Skille do przeczytania:** `.agents/skills/frontend-design/SKILL.md` (dla uproszczenia copy na `PaywallScreen`).
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/paywall/services/subscription_service.dart` (L23–55, L1767–1810, L2117–2137)
  - `lib/features/paywall/paywall_screen.dart` (L17–160, L500–850)
  - `lib/features/exam/exam_results_screen.dart` (L907–1060, L1301–1410)
  - `test/features/paywall/paywall_screen_test.dart` & `test/features/paywall/osk_voucher_entitlement_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. W `SubscriptionService`: zachowaj metodę `tryConsumeDailyExam()` (dla wstecznej kompatybilności testów!), ale dodaj bezpieczny mechanizm `consumeDailyExamOnCompletion()` lub `refundUnusedDailyExam()` wywoływany, jeśli użytkownik przerwał swój pierwszy darmowy egzamin przed udzieleniem min. 5 odpowiedzi (`answeredCount < 5`) — dzięki temu przypadkowe kliknięcie „Wstecz” na 1. pytaniu nie marnuje jedynej darmowej szansy!
  2. Na `ExamResultsScreen`: dla użytkownika `!isProUser`, po pokazaniu wyniku `XX / 74 pkt` oraz pierwszej analizy strat punktowych (`_CategoryLossAnalysisCard`), wyświetl delikatną, nienachalną kartę wartości PRO (`Key('exam_results_pro_upsell_card')`) wskazującą najgorszy dział użytkownika (np. `Straciłeś najwięcej punktów w: Pierwszeństwo przejazdu — odblokuj pełne 22 działy i Top 100 Pułapek`).
  3. Na `PaywallScreen`: ustaw `PaywallPlan.quarterly` jako domyślnie zaznaczoną rekomendację (`initialPlan`), skróć listę korzyści PRO do maksymalnie 4 konkretnych punktów (z wyraźnym `ThemeMode.light`/`dark`).
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ usuwania lub zmiany sygnatury `tryConsumeDailyExam()` i `SubscriptionPaywallTriggers.guardDailyExam()` (istniejące testy na nich polegają).
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Dopisz w `test/features/paywall/paywall_screen_test.dart` test sprawdzający domyślne zaznaczenie planu oraz brak błędu na małym ekranie `375×812`.
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/paywall/paywall_screen_test.dart test/features/paywall/osk_voucher_entitlement_test.dart`

---

### PROMPT 13 `[HYDROGEN]`: Stany ładowania bez migających zer (`0%`) i zero CLS + puste stany filtrów
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[HYDROGEN]`** → `model="flash_lite"`. Ściśle wskazane 4 miejsca: zamiana pustych stanów i szkieletów.
- **Wymagane Skille do przeczytania:** Brak (jasna specyfikacja poniżej).
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/dashboard/dashboard_screen.dart` (L240–360 — stan `_isLoading` / inicjalizacja repozytoriów)
  - `lib/kategorie.dart` (L180–340 — budowanie listy działów i `onTap` pustego działu)
  - `lib/features/signs/road_signs_home_screen.dart` (L180–290 — pigułka licznika znaków podczas ładowania)
  - `lib/features/exam/exam_hub_screen.dart` (L680–820 — pusty stan filtra arkuszy)
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. W `dashboard_screen.dart`: gdy `!QuestionRepository.instance.isInitialized || !ProgressRepository.instance.isInitialized`, wyświetl lekki szkielet ładowania (boxy `colors.surfaceElevated` o zaokrągleniu `18 px`) zamiast fałszywych `0%` / `0 / 0 pytań`.
  2. W `kategorie.dart`: zamień goły `CircularProgressIndicator()` w trakcie ładowania na 4 karty szkieletowe o stałej wysokości `88 px`, a przy kliknięciu działu, w którym `questions.isEmpty`, wywołaj `ScaffoldMessenger.of(context).showSnackBar(...)` z czytelnym komunikatem zamiast cichego `return`. **Zachowaj `ListView.builder` jako ostatni `Scrollable` na ekranie.**
  3. W `road_signs_home_screen.dart`: nadaj pigułce licznika znaków podczas ładowania stałą wysokość (`SizedBox(height: 32)`), aby wyeliminować skok układu (CLS).
  4. W `exam_hub_screen.dart`: w pustym stanie przefiltrowanych arkuszy wyświetl nazwę aktywnego filtra i przycisk `Wyczyść filtr` resetujący `ExamSheetStatusFilter.all`.
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ użycia `shimmer` nieskończonego gdy `MediaQuery.disableAnimationsOf(context)` jest `true` — użyj statycznego koloru `colors.surfaceElevated`.
  - ZAKAZ zmiany kolejności `ListView.builder` w `kategorie.dart` (test `thematic_categories_grouping_test.dart` szuka go jako ostatniego `Scrollable`).
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/core/theme/daylight_ux_architecture_audit_test.dart test/features/learning/thematic_categories_grouping_test.dart test/features/exam/exam_hub_minimal_layout_test.dart`

---

### PROMPT 14 `[NEON]`: Tokeny tekstowe WCAG AA (`>= 4.5:1`) w `AppColors` i podniesienie mikro-typografii `< 12 px`
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`. Awansowano z Hydrogena, ponieważ obejmuje 6 plików i weryfikację kontrastu względem `daylight_ux_architecture_audit_test.dart` i `app_theme_test.dart`.
- **Wymagane Skille do przeczytania:** `.agents/skills/ui-ux-pro-max/SKILL.md` (tylko sekcja Contrast & Typography).
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/core/theme/app_colors.dart` (L130–291 — `AppColorExtension`)
  - `lib/core/theme/app_theme.dart` (L1–220)
  - `lib/features/dashboard/dashboard_screen.dart` (przeszukaj `fontSize: 10` / `fontSize: 11` w `dashboard_screen.dart`)
  - `lib/features/exam/exam_hub_screen.dart`, `lib/features/signs/road_signs_home_screen.dart`, `lib/features/profile/presentation/profile_screen.dart` (tylko wystąpienia `fontSize:` < 12 i kolorów statusowych)
  - `test/core/theme/app_theme_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. W `AppColorExtension` (`lib/core/theme/app_colors.dart`) dodaj 5 nowych tokenów z domyślnymi wartościami w `light` i `dark`, w `copyWith` oraz w `lerp`:
     - `primaryText`: Light `Color(0xFF1D4ED8)`, Dark `Color(0xFF60A5FA)`
     - `successText`: Light `Color(0xFF047857)`, Dark `Color(0xFF34D399)`
     - `warningText`: Light `Color(0xFFB45309)`, Dark `Color(0xFFFBBF24)`
     - `secondaryText`: Light `Color(0xFF0369A1)`, Dark `Color(0xFF38BDF8)`
     - `textCaption`: Light `Color(0xFF475569)`, Dark `Color(0xFFCBD5E1)`
  2. W `app_theme.dart` użyj tych tokenów w `navigationBarTheme`, `textButtonTheme`, `tabBarTheme` dla małych etykiet i ikon statusowych.
  3. W `dashboard_screen.dart`, `exam_hub_screen.dart`, `road_signs_home_screen.dart` i `profile_screen.dart` przepnij małe teksty statusowe na `colors.primaryText` / `successText` / `warningText` / `textCaption` oraz podnieś surowe `fontSize: 10..11.5` do `>= 12.0` (używając `AppTypography.bodySmall` lub `AppTypography.labelMedium`), uważając by na szerokości `375 px` nie wywołać zawijania w jednej linii (`maxLines` / `Flexible`).
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ używania jasnego `#10B981` lub `#F59E0B` jako koloru tekstu na białym tle (kontrast < 4.5:1!).
  - ZAKAZ wywoływania `RenderFlex overflowed` na `375×812` po powiększeniu czcionki do `12 px`.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Dopisz w `test/core/theme/app_theme_test.dart` asercję kontrastu WCAG AA (`computeLuminance` ratio `>= 4.5`) dla wszystkich 5 nowych tokenów względem `light.card` i `dark.card`.
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/core/theme/app_theme_test.dart test/core/theme/daylight_ux_architecture_audit_test.dart`

---

### PROMPT 15 `[NEON]`: Cele dotyku `>= 44×44 px`, odstępy `>= 8 px` i usunięcie podwójnych obszarów klikalnych
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`. Awansowano z Hydrogena, ponieważ przebudowa `InkWell` w dużych plikach łatwo powoduje regresje layoutu lub testów.
- **Wymagane Skille do przeczytania:** `.agents/skills/mobile-native/SKILL.md` (sekcja tap targets).
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/dashboard/dashboard_screen.dart` (L832–960, L1965–2060)
  - `lib/kategorie.dart` (L380–540 — `_ThematicGroupFilterBar` i chipy statusu)
  - `lib/features/exam/exam_hub_screen.dart` (L1341–1424, L1652–1768, L1888–2005)
  - `lib/features/signs/road_signs_home_screen.dart` (L2049–2231 — `_SimulatorToolCard`)
  - `lib/features/profile/presentation/profile_screen.dart` (L725–868 — `_LegalAndDataCard`)
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. Zapewnij `ConstrainedBox(constraints: BoxConstraints(minWidth: 44, minHeight: 44))` lub `SizedBox(height: 44)` / `MaterialTapTargetSize.padded` na:
     - linkach prawnych w `_GovernmentDisclaimerBanner` (`dashboard_screen.dart`) i `_LegalAndDataCard` (`profile_screen.dart`),
     - pillach w `_DashboardTopBar`, chipach w `kategorie.dart` (minimalny odstęp `SizedBox(width: 8)` / `spacing: 8`),
     - `_ModeToggleOption`, `_FormatActionCard` (`exam_hub_screen.dart`),
     - wtórnym przycisku wewnątrz `_SimulatorToolCard` (`road_signs_home_screen.dart`).
  2. Usuń duplikację kliknięcia (`InkWell` wewnątrz `InkWell` lub karta z `onTap` + przycisk wewnątrz robiący to samo):
     - W `_SpecialModeTileCard` i `_FormatActionCard` zostaw pojedynczy interaktywny root z jedną etykietą `Semantics`, a przycisk wewnątrz zamień na czysto wizualny element `ExcludeSemantics`.
     - W `_SimulatorToolCard`: jeśli karta ma 2 niezależne akcje (główna + wtórna), rozdziel je jako rodzeństwo w `Column`/`Row`, bez zagnieżdżania jednego `InkWell` w drugim.
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ łamania istniejących kluczy `Key('...')` w kartach `ExamHubScreen`, `DashboardScreen` i `RoadSignsHomeScreen`.
  - ZAKAZ dopuszczenia do `RenderFlex overflowed` na szerokości `375 px`.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/exam/exam_hub_minimal_layout_test.dart test/features/signs/road_signs_home_segmented_ux_test.dart test/features/learning/thematic_categories_grouping_test.dart`

---

### PROMPT 16 `[NEON]`: Spójność kart (`craft-floor.md`) i usunięcie zagnieżdżonych kart w Hero i Profilu
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`. Awansowano z Hydrogena ze względu na wrażliwość strukturalną `UnifiedHeroNextStepCard` i `ProfileScreen` w testach organizacyjnych.
- **Wymagane Skille do przeczytania:** `.agents/skills/impeccable/SKILL.md` (sekcja spójności kart / bez zagnieżdżonych obramowań).
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/dashboard/dashboard_screen.dart` (L1032–1466 — `UnifiedHeroNextStepCard`)
  - `lib/features/profile/presentation/profile_screen.dart` (L38–260, L1364–1782 — `_ProfileIosGroupedCard`, `_StudentOskFolderCard`, `_InstructorOskZoneCard`)
  - `test/core/theme/daylight_ux_architecture_audit_test.dart` & `test/features/profile/profile_screen_organization_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. W `UnifiedHeroNextStepCard` (`dashboard_screen.dart:1032-1466`): zastąp wewnętrzne zagnieżdżone obramowane boksy (`unified_hero_daily_streak_strip`, `dashboard_expand_ai_plan_toggle`) płaskimi sekcjami oddzielonymi subtelnym tłem `colors.surfaceElevated` (bez własnego `Border.all` ani cienia!) lub cienką linią `Divider(height: 1, color: colors.border)`.
  2. W `ProfileScreen`: ujednolić mieszane style surowych `Card(borderRadius: 22)` i `_ProfileIosGroupedCard` do spójnego kontenera zgodnego z `AppCard` (`borderRadius: BorderRadius.circular(18)`, `colors.card`, `colors.border`), zachowując wszystkie klucze testowe (`profile_student_osk_folder_card`, `profile_instructor_zone_card`).
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ usuwania kluczy `Key('unified_hero_daily_streak_strip')`, `Key('dashboard_expand_ai_plan_toggle')`, `Key('profile_student_osk_folder_card')`, `Key('profile_instructor_zone_card')`.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/core/theme/daylight_ux_architecture_audit_test.dart test/features/profile/profile_screen_organization_test.dart`

---

### PROMPT 17 `[HYDROGEN]`: Eliminacja *AI slop* (emoji, ALL-CAPS eyebrows, numerki `1/2/3`) i naprawa `Semantics`
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[HYDROGEN]`** → `model="flash_lite"`. Precyzyjne, punktowe podmiany tekstu/ikon/Semantics w 3 plikach.
- **Wymagane Skille do przeczytania:** Brak.
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/exam/exam_hub_screen.dart` (wyszukaj wyłącznie linie zawierające `🛡️`, `🔥`, `toUpperCase()` lub stałe ALL-CAPS nagłówków)
  - `lib/features/profile/presentation/profile_screen.dart` (L1295–1363 — `_ProfileSectionGroupHeader`)
  - `lib/features/dashboard/dashboard_screen.dart` (L832–940 `_DashboardTopBar`, L1965–2060 `_GovernmentDisclaimerBanner`, L2067–2133 `_SheetOptionTile`)
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. W `exam_hub_screen.dart`: zamień emoji osadzone w napisach (`🛡️`, `🔥`) na ikony wektorowe (`Icons.verified_user_outlined`, `Icons.local_fire_department_rounded`) w `Row` z `SizedBox(width: 6)`. Krzykliwe napisy ALL-CAPS typu `EGZAMIN PAŃSTWOWY • 1:1` zamień na czytelny Sentence case (bez zbędnych kropek `•`).
  2. W `profile_screen.dart` (`_ProfileSectionGroupHeader`, L1295): usuń dekoracyjny okrągły numerek `1`, `2`, `3` przy tytułach sekcji, zostawiając czystą ikonę tematyczną i nazwę sekcji.
  3. Dopnij `Semantics`:
     - `_SheetOptionTile`: `Semantics(button: true, selected: isSelected, excludeSemantics: true, label: title)`
     - badge passy w `_DashboardTopBar`: `Semantics(label: 'Aktualna passa nauki: $streak dni')`
     - linki rządowe w `_GovernmentDisclaimerBanner`: `Semantics(link: true)`.
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ zmieniania treści testowanych przez `exam_hub_minimal_layout_test.dart` lub `profile_screen_organization_test.dart` bez sprawdzenia czy dany test nie szuka dokładnego stringa `find.text(...)` (jeśli szuka — dopasuj z uwagą lub użyj `find.textContaining`).
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/exam/exam_hub_minimal_layout_test.dart test/features/profile/profile_screen_organization_test.dart`

---

### PROMPT 18 `[NEON]`: `RoadSignsHomeScreen` — wyszukiwarka wewnątrz zakładki `Znaki`, adaptacja Dark Mode i natywna fizyka przewijania
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`. Awansowano z Hydrogena, ponieważ przeniesienie `signs_global_search_field` do zakładki 0 może wymagać świadomego zgrania z testami `road_signs_home_segmented_ux_test.dart` i `road_signs_test.dart`.
- **Wymagane Skille do przeczytania:** `.agents/skills/mobile-native/SKILL.md` (fizyka przewijania platformy).
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/signs/road_signs_home_screen.dart` (L280–580, L740–790, L1540–1600)
  - `test/features/signs/road_signs_home_segmented_ux_test.dart` & `test/features/signs/road_signs_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. Przenieś pasek wyszukiwarki `TextField(key: Key('signs_global_search_field'))` spod globalnego nagłówka pod `DaylightSegmentedTabs` **wewnątrz zakładki `0 (Znaki)`**, tak aby na zakładkach `Symulatory & Ściąga` oraz `Plac WORD & Auto` nie zabierał miejsca na górze ekranu.
  2. Zastąp sztywne `Colors.white` na kontenerach miniatur znaków (`L759`, `L1563` — sprawdź dokładne wystąpienia `Colors.white` w pliku) adaptacyjnym tłem: `isDark ? colors.surfaceElevated : Colors.white` z delikatnym obramowaniem `colors.border`. W `AppBar` ustaw `surfaceTintColor: Colors.transparent`.
  3. Usuń ręcznie wymuszone `BouncingScrollPhysics()` z list w `RoadSignsHomeScreen`, przywracając domyślną fizykę platformy (Android clamping / iOS bouncing).
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ zmiany klucza `Key('signs_global_search_field')` lub `Key('knowledge_hub_segmented_tabs')`.
  - Sprawdź i uruchom oba testy znaków — jeśli `road_signs_home_segmented_ux_test.dart` sprawdzał widoczność `signs_global_search_field` przed przełączeniem na zakładkę 0, zakładka 0 jest domyślna, więc nadal będzie przechodzić; jeśli sprawdzał na zakładce 1, zaktualizuj asercję zgodnie z nową architekturą.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/signs/road_signs_home_segmented_ux_test.dart test/features/signs/road_signs_test.dart`

---

### PROMPT 19 `[HYDROGEN]`: Ergonomia strefy kciuka (Thumb Zone) w `DashboardScreen` i `ExamHubScreen`
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[HYDROGEN]`** → `model="flash_lite"`. Proste, precyzyjnie opisane zmiany w 2 miejscach.
- **Wymagane Skille do przeczytania:** Brak.
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/dashboard/dashboard_screen.dart` (L832–1005 — `_DashboardTopBar`)
  - `lib/features/exam/exam_hub_screen.dart` (L1769–1887 — `_SecondaryFormatsAndHistoryRow`)
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. W `_DashboardTopBar` (`dashboard_screen.dart`): odchudź górny pasek (pozostawiając powitanie/kategorię, licznik passy, `Key('dashboard_global_search_button')` oraz przełącznik motywu), upewniając się, że żadna kontrolka w górnym pasku nie ma wysokości `< 44 px` ani zbędnego tłoku na `375 px`.
  2. W `exam_hub_screen.dart`: upewnij się, że przycisk/kafelek prowadzący do `Historii Egzaminów` (`/exam/history`) jest bezpośrednio klikalny i widoczny w strefie kart `_SecondaryFormatsAndHistoryRow` w zasiegu kciuka (a nie schowany wyłącznie w prawym górnym rogu `AppBar`).
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ usuwania `Key('dashboard_global_search_button')` ani `ThemeQuickTogglePill` z `_DashboardTopBar` (wymagane przez `daylight_ux_architecture_audit_test.dart`!).
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/core/theme/daylight_ux_architecture_audit_test.dart test/features/exam/exam_hub_minimal_layout_test.dart`

---

### PROMPT 20 `[CARBON]`: Fizyka sprężynowa `SpringSimulation` + `reduceMotion` w `AppCard` i przesuwny wskaźnik w `DaylightSegmentedTabs`
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[CARBON]`** → `model="pro"` (lub `"inherit"`). Fizyka `SpringSimulation` i bezbłędna synchronizacja `LayoutBuilder` w kontrolce tabów.
- **Wymagane Skille do przeczytania:**
  - `.agents/skills/apple-design/SKILL.md`
  - `.agents/skills/animate/SKILL.md`
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/shared/widgets/app_card.dart` (L1–220 — cały plik jest mały)
  - `lib/shared/widgets/daylight_segmented_tabs.dart` (L1–320 — cały plik jest mały)
  - `test/shared/widgets/daylight_segmented_tabs_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. W `AppCard`: zastąp `AnimatedScale` kontrolerem `AnimationController.unbounded(vsync: this)` z wartością początkową `1.0` oraz `SpringSimulation(const SpringDescription.withDampingRatio(mass: 1.0, stiffness: 520.0, ratio: 1.0), currentScale, targetScale, 0.0)` sterującym `Transform.scale`. Gdy `MediaQuery.disableAnimationsOf(context)` jest `true`, całkowicie pomiń skalowanie (`scale == 1.0`, zero animacji). Pamiętaj o `dispose()` kontrolera.
  2. W `DaylightSegmentedTabs`: wewnątrz `LayoutBuilder` oblicz dokładną szerokość i pozycję aktywnego segmentu w `Stack` i dodaj pod etykietami **wspólny przesuwny wskaźnik („sliding pill”)** napędzany kontrolerem/sprężyną (lub `AnimatedPositioned` / `SpringSimulation`, `<= 240 ms`), który płynnie przechodzi przy szybkim klikaniu i nawigacji klawiaturą w `_handleKeyEvent`. Przy `MediaQuery.disableAnimationsOf(context)` przełączaj natychmiastowo (`Duration.zero`).
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ zostawienia niezwolnionego `AnimationController` (wyciek Tickerów wywali testy widżetowe!).
  - ZAKAZ łamania kluczy testowych i obsługi klawiatury w `DaylightSegmentedTabs`.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Dopisz w `test/shared/widgets/daylight_segmented_tabs_test.dart` test przełączania z `MediaQuery(data: MediaQueryData(disableAnimations: true), ...)` bez wycieków tickerów.
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/shared/widgets/daylight_segmented_tabs_test.dart test/core/theme/daylight_ux_architecture_audit_test.dart`

---

### PROMPT 21 `[CARBON]`: Fiszki 1:1 bez `setState` na ruch — `SpringSimulation` swipe z pędem rzutu i obrót 3D `<= 260 ms`
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[CARBON]`** → `model="pro"` (lub `"inherit"`). Fizyka gestów 1:1 bez `setState`, `velocity handoff` i łapanie karty w locie.
- **Wymagane Skille do przeczytania:**
  - `.agents/skills/gestures/SKILL.md`
  - `.agents/skills/apple-design/SKILL.md`
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/learning/flashcards_screen.dart` (L625–730, L975–1160)
  - `test/features/learning/flashcards_legal_and_svg_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. Zastąp stanowe `_dragOffsetX` w `setState` kontrolerem `AnimationController.unbounded(vsync: this)` (`_swipeController`) i `AnimatedBuilder` owijającym `Transform.translate` + `Transform.rotate` (`angle = offsetX * 0.0008`).
  2. W `onHorizontalDragStart`: wywołaj `_swipeController.stop()` (łapanie karty w locie bez przeskoku!). W `onHorizontalDragUpdate`: przypisuj `_swipeController.value += details.delta.dx;` (**zero `setState` na każdą klatkę**!).
  3. W `onHorizontalDragEnd`: użyj `details.velocity.pixelsPerSecond.dx` (lub przekroczonego progu odległości/prędkości):
     - Jeśli decyzja podjęta (np. `abs(offset) > width * 0.28 || abs(vx) > 650`): uruchom `SpringSimulation(SpringDescription.withDampingRatio(mass: 1.0, stiffness: 320.0, ratio: 0.85), currentX, targetOffscreenX, vx)` i po zakończeniu zaaplikuj ocenę karty, a następnie wyzeruj kontroler dla nowej karty.
     - Jeśli rezygnacja: `SpringSimulation(..., currentX, 0.0, vx)` z `ratio: 0.92`.
  4. Przyspiesz obrót 3D karty (`_isFlipped`) na dedykowanym `AnimationController(duration: const Duration(milliseconds: 250), vsync: this)` (przerywalnym — ponowny tap w trakcie obrotu odwraca kierunek `forward`/`reverse`) i dodaj pod spodem podgląd kolejnej karty ze skalą `0.95 -> 1.0` interpolowaną z `_swipeController.value`. Respektuj `MediaQuery.disableAnimationsOf(context)`.
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ wywoływania `setState(() { _dragOffsetX += ... })` w `onHorizontalDragUpdate`.
  - ZAKAZ pozostawienia niezdisposowanych kontrolerów animacji.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/learning/flashcards_legal_and_svg_test.dart`

---

### PROMPT 22 `[CARBON]`: Unifikacja pętli SM-2 w Fiszkach, blokada przedwczesnej oceny przed flipem i progresywny rewers
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[CARBON]`** → `model="pro"` (lub `"inherit"`). Edytuje ten sam złożony plik co Prompt 21 i łączy `FlashcardProgressStore` ze `SpacedRepetitionService`.
- **Wymagane Skille do przeczytania:**
  - `.agents/skills/academy-guide/SKILL.md`
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/learning/flashcards_screen.dart` (L180–210, L650–730, L1530–1650)
  - `lib/core/services/spaced_repetition_service.dart` (L1–267)
  - `test/features/learning/flashcards_legal_and_svg_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. W `FlashcardsScreen`: gdy `!_isFlipped`, zamiast 3 aktywnych przycisków samooceny (`[1] Nie pamiętam / [2] Przypominam / [3] Opanowane`) pokaż jeden czytelny przycisk główny `Odwróć kartę i sprawdź odpowiedź` (zapobiega losowemu klikaniu bez przeczytania odpowiedzi!).
  2. Po ocenie karty:
     - Połącz `FlashcardProgressStore` ze `SpacedRepetitionService.instance.recordAnswer(...)`, zapisując realną datę `nextReviewAt` w `SharedPreferences` (zamiast sztywnego czasu bez algorytmu).
     - Kartę ocenioną jako `dontRemember` wsuń ponownie do bieżącej kolejki z opóźnieniem `3..5` pozycji (jeśli w kolejce jest wystarczająco kart, w przeciwnym razie na koniec), aby kursant od razu ją utrwalił w tej samej sesji.
  3. Na `_FlashcardBackFace`: domyślnie pokazuj poprawną odpowiedź i krótkie uzasadnienie, a pigułki `Podstawa prawna` oraz `Pułapka WORD` umieść w zwijanym panelu szczegółów (progresywne ujawnianie), bez łamania kluczy testowych w `flashcards_legal_and_svg_test.dart`.
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ naruszania fizyki `SpringSimulation` z Promptu 21!
  - ZAKAZ pomijania zapisu `SharedPreferences` w `FlashcardProgressStore`.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Dopisz w `test/features/learning/flashcards_legal_and_svg_test.dart` test ponownego wsunięcia karty `dontRemember` w tej samej sesji oraz widoczności przycisku odwrócenia przed flipem.
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/learning/flashcards_legal_and_svg_test.dart`

---

### PROMPT 23 `[NEON]`: `RoadSignBadge` — opcjonalny `heroTag`, press feedback `0.96`, `InteractiveViewer` i `swipe-to-dismiss`
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`. Awansowano z Hydrogena, ponieważ zduplikowany `Hero` tag przy powtarzających się znakach na liście powoduje twardy wyjątek Fluttera, a `InteractiveViewer` i `GestureDetector` wymagają koordynacji!
- **Wymagane Skille do przeczytania:** `.agents/skills/gestures/SKILL.md`
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/signs/widgets/road_sign_badge.dart` (L19–250, L311–592)
  - `test/features/signs/road_signs_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. Dodaj do `RoadSignBadge` opcjonalny parametr `final Object? heroTag;` (domyślnie `null`). Owijaj tarczę znaku w `Hero(tag: heroTag!, ...)` **TYLKO wtedy**, gdy `heroTag != null && !MediaQuery.disableAnimationsOf(context)` — dzięki temu lista 418 znaków lub 2 jednakowe znaki `B-20` na jednym ekranie **nigdy** nie rzucą błędu `There are multiple heroes that share the same tag`! W `RoadSignDetailScreen` (główna tarcza 148 px) oraz wewnątrz modalu powiększenia przekaż unikalny `heroTag`.
  2. Dodaj na `RoadSignBadge` (gdy `interactiveZoomOnTap == true` i `!disableAnimationsOf`) płynny press feedback `scale(0.96)` przy `onTapDown` / `onTapUp` / `onTapCancel`.
  3. W `_RoadSignZoomDialog`:
     - Owiń powiększoną tarczę w `InteractiveViewer(transformationController: _zoomCtrl, minScale: 1.0, maxScale: 3.0)`.
     - Dodaj pionowy gest przesuwania (`onVerticalDragUpdate` / `onVerticalDragEnd`) zamykający modal po przekroczeniu progu (`dy.abs() > 110 || vy.abs() > 700`) **wyłącznie wtedy**, gdy `_currentScale <= 1.02` (żeby przesuwanie powiększonego znaku nie zamykało przypadkowo okna!).
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ użycia samego `signCode` jako globalnego `Hero` tagu dla wszystkich instancji `RoadSignBadge` (powoduje crash!).
  - ZAKAZ zamykania modalu podczas przesuwania przybliżonego obrazu (`scale > 1.02`).
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Dopisz w `test/features/signs/road_signs_test.dart` test wielokrotnego renderowania `RoadSignBadge(code: 'B-20')` na tym samym ekranie bez wyjątku `Hero` oraz otwarcia `_RoadSignZoomDialog` z `InteractiveViewer`.
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/signs/road_signs_test.dart`

---

### PROMPT 24 `[NEON]`: `QuestionScreen` — pełne wsparcie `reduceMotion`, płynne sekcje po odpowiedzi i animowany `PjmPipOverlay`
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`.
- **Wymagane Skille do przeczytania:** `.agents/skills/animate/SKILL.md`
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/learning/question_screen.dart` (L385–480, L730–825, L1090–1115, L1630–1670)
  - `test/features/learning/question_search_advanced_filters_test.dart` (lub inne testy `QuestionScreen` w `test/features/learning/`)
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. W `_goToPrevious`, `_goToNext` i w `TweenAnimationBuilder` paska postępu sprawdź `final reduceMotion = MediaQuery.disableAnimationsOf(context);`: gdy `true`, użyj `_pageController.jumpToPage(...)` oraz `Duration.zero` (bez animacji).
  2. Owiń `RelatedRoadSignsStrip` oraz `_MatchedOskLectureBridgeCard` w płynne wejście `AnimatedSize(duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 200), curve: Curves.easeOutCubic)` + `AnimatedOpacity` po udzieleniu odpowiedzi.
  3. W `_QuestionBottomBar` zastosuj `AnimatedContainer` (`180 ms`, `Duration.zero` przy `reduceMotion`), a w `PjmPipOverlay` dodaj wejście ze skali `0.94 -> 1.0` oraz płynne dokowanie do krawędzi po puszczeniu palca (`AnimatedPositioned`).
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ dodawania długich (> 300 ms) lub sprężynujących przesadnie przejść na przyciskach odpowiedzi (odpowiedź musi reagować natychmiastowo!).
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/learning/`

---

### PROMPT 25 `[NEON]`: `ExamQuestionScreen` — eliminacja mignięcia wideo przy wyjściu, `reduceMotion` na zegarze i naprawa `TweenAnimationBuilder`
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`.
- **Wymagane Skille do przeczytania:** `.agents/skills/animate/SKILL.md`
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/exam/exam_question_screen.dart` (L390–400, L660–675, L1230–1285, L1430–1445, L2300–2315, L2460–2590)
  - `test/features/exam/desktop_word_exam_station_test.dart` & `test/features/exam/hardcore_word_stress_exam_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. Usuń mignięcie pustym `SizedBox.shrink()` podczas `_isExitingQuestion` — utrzymaj wyrenderowaną ostatnią klatkę pytania (z zablokowanymi interakcjami `IgnorePointer`) lub zastosuj subtelny `AnimatedOpacity(opacity: _isExitingQuestion ? 0.0 : 1.0, duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 160))` aż do zakończenia `pushReplacement`.
  2. Wyłącz `_pulseController.repeat()` gdy `MediaQuery.disableAnimationsOf(context)` jest `true` (zostaw samą wyraźną zmianę koloru na czerwony bez migotania!).
  3. Napraw `TweenAnimationBuilder<Color?>` i `TweenAnimationBuilder<double>` na pasku czasu (usuń zbędne `begin == end`, ustaw `curve: Curves.easeOutCubic` i `duration: reduceMotion ? Duration.zero : ...`).
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ naruszania logiki czasu WORD (`20s` + `15s` podstawowe, `50s` specjalistyczne) ani dźwięku tykania w `HardcoreWordStress`.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/exam/desktop_word_exam_station_test.dart test/features/exam/hardcore_word_stress_exam_test.dart`

---

### PROMPT 26 `[NEON]`: `OskLecturePlayerScreen` — kierunkowe przejścia slajdów, redukcja obciążenia poznawczego i pierwsza próba `inlineCheck`
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`.
- **Wymagane Skille do przeczytania:**
  - `.agents/skills/academy-guide/SKILL.md`
  - `.agents/skills/animate/SKILL.md`
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/osk/presentation/osk_lecture_player_screen.dart` (L1–180, L500–850)
  - `test/features/osk/osk_lecture_player_screen_test.dart` & `test/features/osk/osk_lecture_player_v2_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. W `_goToSlide` dodaj kierunkowe przejście treści slajdu (`AnimatedSwitcher`, `180 ms`, `Curves.easeOutCubic`, wyłączone przy `disableAnimationsOf`) oraz `AnimatedSize` + `FadeTransition` dla przełączania `_bilingualModeEnabled` i pojawiania się `osk_lecture_inline_explanation`.
  2. Na ekranach mobilnych (`!isDesktop`) zgrupuj bloki poboczne (`Zestawienie porównawcze`, `Jak zapamiętać`, `W praktyce`) w zwijaną kartę/sekcję kontekstową (`ExpansionTile` / przycisk rozwijania z zachowaniem pełnej widoczności głównej treści slajdu), **zachowując w 100% dotychczasową pełną widoczność i klucze testowe na desktopie (`isDesktop == true`)** dla `osk_lecture_player_v2_test.dart`.
  3. Rejestruj wynik pierwszej próby w `inlineCheck` (czy wybrano poprawnie za 1. razem) i pokazuj zwięzłą informację zwrotną przy przycisku `Następny slajd`.
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ psucia kompaktowego jednolinijkowego paska dolnego i ukrytego `NavigationBar` (`rootNavigator: true`), które zostały już dopracowane w `osk_lecture_player_screen.dart`!
  - ZAKAZ ukrywania kluczy testowych wymaganych na desktopie przez `osk_lecture_player_v2_test.dart`.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/osk/osk_lecture_player_screen_test.dart test/features/osk/osk_lecture_player_v2_test.dart`

---

### PROMPT 27 `[NEON]`: Pętle treningowe w `Top 100 Pułapek`, `ReviewCenterScreen` i blokada Etapu 4 OSK
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`. Domknięcie pętli edukacyjnych SM-2 i czytelności lejka OSK.
- **Wymagane Skille do przeczytania:** `.agents/skills/academy-guide/SKILL.md`
- **Kontekst Oszczędności Tokenów (Czytaj TYLKO te pliki i zakresy linii):**
  - `lib/features/learning/exam_traps_screen.dart` (L563–760, L1136–1260, L1634–1820)
  - `lib/features/saved/review_center_screen.dart` (L34–240, oraz sekcja `ReviewQuestionSessionScreen` i `_ReviewCenterTopSummary`)
  - `lib/features/osk/presentation/osk_course_roadmap_screen.dart` (sekcja `_Stage4InternalExamCard` oraz `_OskCourseToolsSectionState`)
  - `test/features/learning/exam_traps_curated_audit_test.dart`, `test/features/saved/review_center_daylight_ux_test.dart`, `test/features/osk/osk_course_roadmap_screen_test.dart`
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. W `exam_traps_screen.dart`:
     - Dodaj filtr `Nieopanowane (X)` pokazujący tylko pułapki jeszcze nieopanowane.
     - Na `ExamTrapBadge` wyświetl dynamiczną punktację z danego pytania (`${question.points} pkt` np. `2 pkt` / `3 pkt` zamiast stałego napisu).
     - W `ExamTrapSolverScreen`: zapisuj wynik przez `SpacedRepetitionService.instance.recordAnswer(...)` oraz po ostatniej pułapce pokaż kartę podsumowania sesji (ile opanowano, ile powtórzyć).
     - W `ExamTrap32ChallengeScreen`: przed zakończeniem testu z nieodpowiedzianymi pytaniami pokaż zwięzły dialog potwierdzenia.
  2. W `review_center_screen.dart`:
     - W `ReviewQuestionSessionScreen`: wywołuj `SpacedRepetitionService.instance.recordAnswer(...)`, pominięte pytania wsuwaj z powrotem na koniec sesji, a po ostatnim pytaniu wyświetl ekran/kartę podsumowania sesji.
     - W `_ReviewCenterTopSummary`: usuń zduplikowane CTA (zostaw jedno główne CTA SM-2 + skrót `review_center_open_mistake_clinic_btn`).
  3. W `osk_course_roadmap_screen.dart`:
     - W `_Stage4InternalExamCard`: wyraźnie oddziel tryb próbny od oficjalnego Egzaminu Wewnętrznego OSK zablokowanego do ukończenia Etapów 1–3.
     - Ustaw `_OskCourseToolsSectionState._isExpanded = false` domyślnie (chyba że test wymaga inaczej — sprawdź `osk_course_roadmap_screen_test.dart` przed zmianą!).
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ usuwania klucza `Key('review_center_open_mistake_clinic_btn')` ani zmiany sygnatury `countMasteredTop100Traps`.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - Komenda: `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/learning/exam_traps_curated_audit_test.dart test/features/saved/review_center_daylight_ux_test.dart test/features/osk/osk_course_roadmap_screen_test.dart`

---

### PROMPT 28 `[CARBON]`: 🏆 Końcowa Certyfikacja Produkcyjna B2C + B2B + 10 Skilli
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[CARBON]`** → `model="pro"` (lub `"inherit"`). Pełna certyfikacja kodu, testów, paczki Web i inspekcja wizualna Chrome DevTools.
- **Wymagane Skille do przeczytania:**
  - `.agents/skills/impeccable/SKILL.md` (końcowy audit wizualny)
- **Kontekst Oszczędności Tokenów:** Tylko pliki raportujące błędy (jeśli wystąpią) oraz `docs/CODE_MAP.md`.
- **Dokładna Specyfikacja Techniczna (Krok po Kroku — Standard Principal Engineer):**
  1. Uruchom `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze` — musi zwrócić `No issues found!`.
  2. Uruchom pełny zestaw wszystkich testów projektu: `export PATH="$HOME/flutter/bin:$PATH" && flutter test --no-pub` — 100% testów musi zakończyć się `PASS` (zero pominięć/błędów).
  3. Zbuduj wersję produkcyjną Web: `export PATH="$HOME/flutter/bin:$PATH" && flutter build web --release` oraz zweryfikuj rozmiar `build/web/assets/` (potwierdź odchudzenie o ~14 MB względem stanu wyjściowego).
  4. Jeśli dostępny jest lokalny serwer + Chrome/DevTools MCP (lub subagent `browser`): sprawdź kluczowe trasy (`/onboarding`, `/dashboard`, `/learn`, `/exam`, `/knowledge`, `/profile`, `/osk/portal`) na `375×812` i `1440×900` w trybie jasnym i ciemnym (zero błędów konsoli JS, zero `RenderFlex overflowed`).
  5. Zaktualizuj `docs/CODE_MAP.md` końcowym wpisem certyfikacyjnym.
- **ZAKAZ SKRÓTÓW I HALUCYNACJI (Twarde Inwarianty):**
  - ZAKAZ odhaczenia tego zadania przy jakimkolwiek niespełnionym warunku lub zignorowanym ostrzeżeniu.
- **Obowiązkowe Testy i Komenda Weryfikacji:**
  - `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub && flutter build web --release`

---

## 5. Uniwersalny Prompt `/run-workflow` do Odtwarzania Kolejki (Orchestrator Carbon + Auto-Routing `pro`/`flash`/`flash_lite` + Auto-Escalation + Auto-Resume 5h)

Skopiuj i wyślij poniższy prompt w czacie — napisze on i uruchomi sekwencyjny skrypt Pythona dla `run_workflow` (`max_concurrency=1`), który chroni zainstalowane skille i sam plik planu przed `git clean`, mapuje tagi na właściwe parametry `model` (`"pro"` / `"flash"` / `"flash_lite"`), automatycznie podnosi model w razie błędu nietokenowego oraz usypia kolejkę na 15 minut przy limicie 5-godzinnym:

```text
/run-workflow Napisz i uruchom sekwencyjny skrypt workflow (max_concurrency=1) realizujący master-kolejkę z `docs/PRODUCTION_BLOCKERS_REPAIR_PLAN.md` (Prompty 01–28) z automatycznym routingiem modeli, Auto-Tier Escalation oraz Auto-Resume po limicie 5-godzinnym.

Zasady działania skryptu Python (`run_workflow`):
0. ZABEZPIECZENIE BAZY PRZED PĘTLĄ: Na samym początku (przed 1. zadaniem) sprawdź `git status --porcelain`. Jeśli w katalogu roboczym są bieżące niezapisane zmiany (w tym `.agents/skills/`, `docs/PRODUCTION_BLOCKERS_REPAIR_PLAN.md`, `docs/SKILLS_UI_UX_MOTION_AUDIT_AND_PLAN.md` oraz ostatnie poprawki mobilne), wykonaj najpierw bezpieczny commit bazowy `git add -A && git commit -m "Chore: zapis bazy skilli i planu naprawczego przed startem kolejki"`, aby późniejsze czyszczenia `git checkout -- . && git clean -fd -e .agents/skills` po przerwanym zadaniu NIGDY nie skasowały samego pliku planu ani skilli!
1. W pętli znajdź pierwsze nieukończone zadanie `- [ ] **PROMPT <NN> [<TAG>]:` w `docs/PRODUCTION_BLOCKERS_REPAIR_PLAN.md` oraz wytnij dokładnie jego pełny blok z Sekcji 4 (od `### PROMPT <NN>` do kolejnego `---`). Jeśli wszystkie 28 zadań mają `[x]`, zakończ workflow z raportem końcowym.
2. PRZED KAŻDYM ZADANIEM sprawdź `git status --porcelain` — jeśli zostały niezatwierdzone zmiany po przerwanym zadaniu, wyczyść je komendą `git checkout -- . && git clean -fd -e .agents/skills`.
3. MAPOWANIE MODELI `agent(..., model=...)` + AUTO-ESCALATION:
   - `[HYDROGEN]` -> start z `model="flash_lite"`
   - `[NEON]` -> start z `model="flash"`
   - `[CARBON]` -> `model="pro"` (lub `"inherit"`)
   - Przekaż w promptcie agenta: dokładny blok `PROMPT <NN>` z Sekcji 4, bezwzględny nakaz czytania wyłącznie `docs/CODE_MAP.md` + wskazanych tam skilli + dokładnych zakresów linii z promptu (zero skanowania całego repozytorium), realizację w 100% zgodnie z `.agents/rules/sniper_mode.md` (dla `PROMPT 02` obowiązkowo przez subagenta `firestore-rules-author`), weryfikację `flutter analyze` + dedykowanych testów, dopisanie 1 linijki do `docs/CODE_MAP.md`, odhaczenie `[x]` w OBU miejscach w `docs/PRODUCTION_BLOCKERS_REPAIR_PLAN.md` (Tablica Postępu + `- **Status:**`) oraz `git add -A && git commit -m "Repair: ukończono zadanie <NN>"`.
4. POST-CONDITION I OBSŁUGA BŁĘDÓW:
   - Po zakończeniu agenta zweryfikuj lokalnie: czy zadanie `<NN>` ma teraz `[x]` w obu miejscach w `docs/PRODUCTION_BLOCKERS_REPAIR_PLAN.md` oraz czy `git status --porcelain` jest czysty.
   - A) Jeśli wystąpił błąd limitu (`429`, `rate limit`, `quota`, `resource exhausted`, `capacity`, `token cutoff`): NIE przerywaj skryptu! Wyczyść zmiany (`git checkout -- . && git clean -fd -e .agents/skills`), odczekaj `await asyncio.sleep(900)` (15 minut) i ponów to samo zadanie na tym samym modelu.
   - B) Jeśli nie było błędu limitu, ale post-condition nie został spełniony (np. tańszy model wyłożył się na teście/analizie): wyczyść zmiany (`git checkout -- . && git clean -fd -e .agents/skills`), podnieś jednorazowo poziom modelu (`flash_lite -> flash`, `flash -> pro`) i ponów zadanie. Jeśli nawet `pro` zawiedzie 2 razy z rzędu na tym samym zadaniu, przerwij pętlę i zaraportuj dokładny log błędu użytkownikowi.
```
