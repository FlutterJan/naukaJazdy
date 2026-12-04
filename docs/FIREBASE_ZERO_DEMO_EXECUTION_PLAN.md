# 🚀 FIREBASE_ZERO_DEMO_EXECUTION_PLAN.md — Plan Przejścia na 100% Produkcyjne Dane w Firebase (Zero-Demo)

> **Cel:** Całkowite usunięcie wszystkich danych przykładowych, sztywnych PIN-ów, fikcyjnych szkół/instruktorów/kursantów i syntetycznych statystyk z [FIREBASE_PRODUCTION_MIGRATION_CHECKLIST.md](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/docs/FIREBASE_PRODUCTION_MIGRATION_CHECKLIST.md) oraz spięcie aplikacji z **Firebase Auth, Cloud Firestore, Cloud Functions v2, Firebase Storage i Firebase Remote Config**, tak aby każda szkoła jazdy (OSK) i każdy kursant wprowadzali i synchronizowali własne, prawdziwe dane.

---

## 1. Szacunek Czasu i Dobór Modeli

| Parametr | Wartość |
| :--- | :--- |
| **Liczba zadań (promptów)** | **12 promptów (`F01`–`F12`)** |
| **Czas pracy autonomicznej AI (`/run-workflow`)** | **~1h 30min – 2h 15min** (mieści się w **1 oknie 5-godzinnym** bez przestojów!) |
| **Jednorazowa konfiguracja po stronie właściciela (Firebase Console / CLI)** | **~20–30 minut** (Krok 0 poniżej — jednorazowe podpięcie Twojego konta Firebase, `flutterfire configure` i wpisanie danych firmy) |
| **Podział modeli (`run_workflow`)** | **`4 × [CARBON]` (`model="pro"`)** • **`6 × [NEON]` (`model="flash"`)** • **`2 × [HYDROGEN]` (`model="flash_lite"`)** |

### Dlaczego taki podział modeli?
- **`[CARBON]` (`model="pro"`) — `F01, F02, F03, F12`:** krytyczne bezpieczeństwo (`firestore.rules` przez `firestore-rules-author`, transakcyjne Cloud Functions TypeScript, prawdziwy `FirebaseAuth` + RBAC) oraz końcowy audyt Zero-Demo i budowa produkcyjna.
- **`[NEON]` (`model="flash"`) — `F04, F05, F06, F07, F08, F09`:** przepięcie ekranów i serwisów Fluttera na nowe kolekcje Firestore/Functions oraz budowa czystych ekranów pustych (*empty states*) i formularzy wprowadzania danych.
- **`[HYDROGEN]` (`model="flash_lite"`) — `F10, F11`:** dwa ściśle izolowane zadania (`question_reports` + `Remote Config` dla CDN oraz ukrycie przycisków „Live Demo” z UI produkcyjnego).

---

## 2. Jak Prawdziwe Dane Są Konfigurowane i Wypełniane (Architektura Przepływu)

### 2.1. Krok 0 — Jednorazowa Konfiguracja Twojego Projektu Firebase (~25 min po Twojej stronie)
1. **Założenie projektu w [Firebase Console](https://console.firebase.google.com/):**
   - Utwórz projekt np. `nauka-jazdy-prod` (region `europe-central2` — Warszawa, dla pełnej zgodności RODO i najniższych opóźnień w Polsce).
   - Przełącz plan na **Blaze (Pay-as-you-go)** (wymagane przez Cloud Functions v2; przy małym ruchu mieścisz się w darmowym limicie Free Tier).
   - Włącz usługi:
     - **Authentication:** `Email/Password` (kadra OSK i kursanci), `Anonymous` (start kursanta B2C bez rejestracji z późniejszym `linkWithCredential`), opcjonalnie `Google` / `Apple`.
     - **Cloud Firestore:** tryb Production, region `europe-central2`.
     - **Firebase Storage:** region `europe-central2` (logo szkół OSK + opcjonalnie paczka mediów).
     - **Firebase Remote Config:** dodaj parametry:
       - `media_cdn_primary_url` (Twój docelowy URL CDN / Firebase Storage / Cloudflare R2),
       - `media_cdn_fallback_url`,
       - `enable_b2b_demo_preview` (`false` na produkcji),
       - `revenuecat_public_api_key_ios` / `revenuecat_public_api_key_android`.
2. **Wygenerowanie plików konfiguracyjnych w repozytorium (terminal):**
   ```bash
   firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure --project=nauka-jazdy-prod --platforms=ios,android,web
   ```
   To wygeneruje: `.firebaserc`, `lib/firebase_options.dart`, `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`.
3. **Ustawienie sekretu Gemini API i wdrożenie backendu:**
   ```bash
   firebase functions:secrets:set GEMINI_API_KEY
   firebase deploy --only firestore,functions,storage
   ```
4. **Wpisanie Twoich prawdziwych danych sprzedawcy (1 dokument w Firestore Console):**
   - Utwórz dokument `platform_config/legal_entity`:
     ```json
     {
       "publisherName": "Twoje Imię i Nazwisko / Nazwa Firmy",
       "legalForm": "Działalność nierejestrowana (art. 5 ustawy Prawo przedsiębiorców)",
       "nip": "brak (działalność nierejestrowana) lub Twój NIP",
       "address": "Twój adres korespondencyjny",
       "iban": "PL...",
       "blikPhone": "+48 ...",
       "supportEmail": "kontakt@twojadomena.pl",
       "rodoEmail": "rodo@twojadomena.pl",
       "vatExemptionNote": "Zwolnienie podmiotowe z VAT na podstawie art. 113 ust. 1 ustawy o VAT."
     }
     ```
   - Od tego momentu Polityka Prywatności, Regulamin, Proformy B2B i Umowy RODO art. 28 automatycznie wyświetlają Twoje prawdziwe dane bez żadnego zahardkodowanego `Sp. z o.o.` ani `jan.zam2006@gmail.com`.

### 2.2. Przepływ Wypełniania Danych przez Szkołę Jazdy (OSK — Dzień 1)
1. **Rejestracja właściciela OSK:** Właściciel wchodzi na `/osk-admin` → zakłada konto (`FirebaseAuth` e-mail + hasło) → wypełnia kreator nowej szkoły (Nazwa OSK, NIP, Nr ewidencyjny ze Starostwa, Miasto, Adres, Telefon, link Google Maps, własny 4-cyfrowy PIN do Kiosku, opcjonalnie wgrywa logo do `Storage`).
2. **Wywołanie `registerOskSchoolOwner` (Cloud Function):** Serwer tworzy `schools/{schoolId}`, `schools/{schoolId}/public/branding`, `schools/{schoolId}/settings/security` (z `kioskPinSha256`) oraz `schools/{schoolId}/members/{uid}` z `role: 'owner'`.
3. **Dodanie kadry i floty:** Właściciel dodaje swoich instruktorów i auta (`schools/{schoolId}/instructors/{id}` + zaproszenie e-mail do `members/{uid}` z `role: 'instructor'`) — zero `Piotra Nowaka` i `DW 4829X`.
4. **Utworzenie grupy i kursantów:** Właściciel tworzy grupę kursową (`schools/{schoolId}/groups/{id}`) i dodaje kursantów ręcznie lub masowo z CSV/PKK (`schools/{schoolId}/students/{id}`).
5. **Wygenerowanie prawdziwych voucherów:** Właściciel klika „Generuj kody” → Cloud Function `issueOskVoucherBatch` zapisuje zahashowane kody w `schools/{schoolId}/vouchers/{id}` i zwraca arkusz QR do druku/wysłania.

### 2.3. Przepływ Wypełniania Danych przez Kursanta (OSK i B2C — Dzień 1)
1. **Start aplikacji:** `FirebaseAuth` loguje kursanta anonimowo (`B2C`) lub przez e-mail/Google/Apple.
2. **Kursant B2C (samodzielny):** Wszystkie postępy nauki, egzaminy, fiszki SM-2 i status PRO (`users/{uid}/entitlements/pro`) synchronizują się pod jego `uid`.
3. **Kursant OSK (z kodem ze szkoły):** Wpisuje/skanuje kod QR od szkoły → Cloud Function `redeemOskVoucher` transakcyjnie zużywa kod, tworzy `schools/{schoolId}/members/{uid}` (`role: 'student'`), podpina jego profil pod `schools/{schoolId}/students/{uid}` i zwraca `schoolId`.
4. **Automatyczna synchronizacja 2-stronna:**
   - Kursant pobiera branding z `schools/{schoolId}/public/branding`, ogłoszenia z `announcements`, zadania domowe z `students/{uid}/assignments`, notatki wykładowcy z `lecturer_notes` i wolne terminy jazd z `schedule`.
   - Jego postęp (`progress/snapshot`), logi czasu art. 23 PoRD (`study_logs`), wyniki egzaminów wewnętrznych (`protocols`) i rezerwacje (`bookDrivingSlot`) są od razu widoczne na laptopie instruktora/właściciela w `/osk-admin`, a trigger Cloud Function aktualizuje prawdziwą analitykę zdawalności w `schools/{schoolId}/analytics/summary`.

---

## 3. Tablica Postępu — Kolejka Migracji Zero-Demo (Prompty F01–F12)

- [x] **PROMPT F01 `[CARBON]`:** Rozszerzenie `docs/FIRESTORE_SCHEMA.md`, `firestore.rules` (przez `firestore-rules-author`), `firestore.indexes.json` oraz `storage.rules` pod 100% kolekcji Zero-Demo
- [x] **PROMPT F02 `[CARBON]`:** Produkcyjne Cloud Functions v2 (`registerOskSchoolOwner`, `verifySchoolPin`, `issueOskVoucherBatch`, `createPairingCustomToken`, `bookDrivingSlot`, `createB2bOrder`, trigger `aggregateSchoolAnalytics`)
- [x] **PROMPT F03 `[CARBON]`:** Prawdziwy `FirebaseAuth` (B2C + B2B OSK), usunięcie PIN-ów `'2026'`/`'1234'` i usunięcie domyślnej szkoły `OSK-EXPERT-WAW` + 25 fikcyjnych kursantów z `OskAdminStateService` i `OskCloudAuthService`
- [x] **PROMPT F04 `[NEON]`:** Kreator Pierwszej Konfiguracji Szkoły OSK, Co-Branding z Firestore (`public/branding`) + upload logo do `Firebase Storage` + konfiguracja PIN-u Kiosku (`verifySchoolPin`) — usunięcie `demoProfiles`
- [x] **PROMPT F05 `[NEON]`:** Serwerowy generator paczek voucherów (`issueOskVoucherBatch`), oferta B2B z prawdziwymi kodami i bezpieczne parowanie urządzeń QR (`createPairingCustomToken`) — usunięcie `_hmacSalt` i `LocalDemoOskVoucherCloudAdapter`
- [x] **PROMPT F06 `[NEON]`:** Moduł Floty i Instruktorów (`schools/{schoolId}/instructors`) + transakcyjny grafik jazd (`schedule` + `bookDrivingSlot`) — usunięcie fikcyjnych instruktorów, tablic `DW ...` i `seed == 1 || 5 || 9`
- [x] **PROMPT F07 `[NEON]`:** Real-time Komunikacja OSK ↔ Kursant w Firestore: Ogłoszenia (`announcements` + `acks`), Zadania Domowe (`assignments`), Grupy Kursowe (`groups`) i Notatki Wykładowcy (`lecturer_notes`)
- [x] **PROMPT F08 `[NEON]`:** Prawdziwa Karta Kursanta (20 zadań WORD + jazdy `practical/skills_checklist`) oraz Real-Time Analityka Zdawalności (`analytics/summary`) — usunięcie `_RawTopicSeed`, `buildSeedChecklist` i generatora `student.id.codeUnits`
- [x] **PROMPT F09 `[NEON]`:** Prawdziwe Dane Prawne i Zamówienia B2B z `platform_config/legal_entity` i `b2b_orders` + synchronizacja uprawnień B2C `users/{uid}/entitlements/pro` — usunięcie fikcyjnej `Sp. z o.o.`, NIP `525-299-10-42` i wykropkowań RODO
- [ ] **PROMPT F10 `[HYDROGEN]`:** Zgłoszenia błędów pytań do Firestore `question_reports` (usunięcie prywatnego Gmaila) + dynamiczne URL-e CDN mediów z Firebase Remote Config (`media_cdn_primary_url` / `fallback`)
- [ ] **PROMPT F11 `[HYDROGEN]`:** Usunięcie przycisków/opisów „Live Demo” z produkcyjnego UI (sterowanie przez Remote Config `enable_b2b_demo_preview = false`) + czyste stany puste (*empty states*) z CTA dla nowych szkół
- [ ] **PROMPT F12 `[CARBON]`:** 🏆 Końcowy Audyt Zero-Demo (`tool/audit_zero_demo_data.dart` w CI), `flutter analyze` (0 błędów), 100% testów PASS i `flutter build web --release`

---

## 4. Szczegółowe Specyfikacje Promptów (F01–F12)

---

### PROMPT F01 `[CARBON]`: Rozszerzenie `FIRESTORE_SCHEMA.md`, `firestore.rules`, `firestore.indexes.json` i `storage.rules`
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[CARBON]`** → `model="pro"`. **OBOWIĄZKOWO deleguj modyfikację `firestore.rules` do subagenta `firestore-rules-author`!**
- **Kontekst Oszczędności Tokenów:** `docs/FIRESTORE_SCHEMA.md`, `docs/FIREBASE_PRODUCTION_MIGRATION_CHECKLIST.md`, `firebase.json`, `firestore.rules`.
- **Specyfikacja:**
  1. Zaktualizuj `docs/FIRESTORE_SCHEMA.md` o wszystkie nowe kolekcje z Sekcji 6 `FIREBASE_PRODUCTION_MIGRATION_CHECKLIST.md`: `platform_config/legal_entity`, `b2b_orders/{orderId}`, `users/{uid}/entitlements/{docId}`, `pairing_tickets/{ticketId}`, `question_reports/{reportId}`, `schools/{schoolId}/settings/security`, `schools/{schoolId}/public/branding`, `schools/{schoolId}/instructors/{id}`, `schools/{schoolId}/groups/{id}`, `schools/{schoolId}/announcements/{id}` (+ `acks/{uid}`), `schools/{schoolId}/students/{id}/assignments/{id}`, `schools/{schoolId}/students/{id}/practical/{docId}`, `schools/{schoolId}/lecturer_notes/{questionId}`, `schools/{schoolId}/analytics/summary`.
  2. **Wywołaj subagenta `firestore-rules-author`** do rozszerzenia `firestore.rules` o powyższe ścieżki z rygorystyczną izolacją `schoolId`, rolami `owner`/`instructor`/`student`, zapisem `b2b_orders`/`entitlements`/`settings/security`/`analytics` wyłącznie przez Admin SDK/Functions, oraz anty-spamowym limitem pól dla `question_reports`.
  3. Utwórz `firestore.indexes.json` (indeksy złożone dla `collectionGroup('vouchers')` po `codeHash`, `schedule` po `instructorUid+startAt`, `announcements` po `createdAt`) oraz `storage.rules` (upload logo OSK do `schools/{schoolId}/branding/*` tylko dla `owner`, limit 2 MB, `image/*`; odczyt publiczny logo) i dopisz je do `firebase.json`.
- **Weryfikacja:** `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`

---

### PROMPT F02 `[CARBON]`: Produkcyjne Cloud Functions v2 (Szkoły, PIN, Vouchery, Parowanie, Grafik, B2B, Analityka)
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[CARBON]`** → `model="pro"`.
- **Kontekst Oszczędności Tokenów:** `functions/src/index.ts`, `functions/package.json`, `docs/FIRESTORE_SCHEMA.md`.
- **Specyfikacja:**
  1. W `functions/src/index.ts` (lub w wydzielonych modułach `functions/src/*.ts` eksportowanych z `index.ts`) zaimplementuj funkcje v2:
     - `registerOskSchoolOwner` (`onCall`): dla zalogowanego użytkownika tworzy w transakcji `schools/{schoolId}`, `public/branding`, `settings/security` (z `kioskPinSha256` z losową solą `crypto.randomBytes(16)`), `members/{uid}` (`role: 'owner'`).
     - `verifySchoolPin` (`onCall`): weryfikuje 4-cyfrowy PIN względem `settings/security` z użyciem `crypto.timingSafeEqual` i rate-limitem prób (max 5 błędnych / 15 min).
     - `issueOskVoucherBatch` (`onCall`): dla `owner` z pulą `availableVouchersCount >= count` generuje kryptograficznie losowe kody (`crypto.randomBytes`), zapisuje `codeHash` (SHA-256) w `schools/{schoolId}/vouchers/{id}`, zmniejsza pulę w transakcji i zwraca jednorazowo jawne kody do druku/SMS.
     - `createPairingCustomToken` (`onCall`): generuje/realizuje jednorazowy bilet w `pairing_tickets/{ticketId}` (TTL 5 min) i zwraca `admin.auth().createCustomToken(uid)` do sparowania Telefon ↔ Laptop.
     - `bookDrivingSlot` (`onCall`): transakcyjnie rezerwuje lub odwołuje (`>= 24h`) termin w `schools/{schoolId}/schedule/{slotId}` weryfikując członkostwo, Przepustkę do Auta i limit 30h.
     - `createB2bOrder` (`onCall`): waliduje NIP, zapisuje zamówienie w `b2b_orders/{orderId}` z danymi do przelewu/BLIKa z `platform_config/legal_entity` i statusem `'pending_transfer'` (dla pakietu startowego `starter_trial_10` z blokadą 1 pakiet na NIP automatycznie ustawia `'paid'` i zasila pulę 10 kodów).
     - `approveB2bOrder` (`onCall` dla super-admina platformy z custom claim `platformAdmin: true`): po zaksięgowaniu ręcznego przelewu lub BLIKa na telefon transakcyjnie zmienia status zamówienia na `'paid'`, zakłada lub aktualizuje `schools/{schoolId}` i zasila pulę `availableVouchersCount`.
     - `aggregateSchoolAnalytics` (`onDocumentWritten` dla `schools/{schoolId}/students/{studentId}/progress/snapshot` i `protocols/{protocolId}`): przelicza realne statystyki zdawalności i 22 działów do `schools/{schoolId}/analytics/summary`.
- **Weryfikacja:** `npm --prefix functions run build` (jeśli `node_modules` obecne) + `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze`

---

### PROMPT F03 `[CARBON]`: Prawdziwy `FirebaseAuth` (B2C + B2B OSK) oraz usunięcie PIN-ów `'2026'`/`'1234'` i szkoły demo `OSK-EXPERT-WAW`
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[CARBON]`** → `model="pro"`.
- **Kontekst Oszczędności Tokenów:** `lib/core/services/firebase_bootstrap.dart`, `lib/main.dart`, `lib/features/osk/services/osk_cloud_auth_service.dart`, `lib/features/osk_admin/services/osk_admin_state_service.dart` (L650–960), `lib/features/osk_admin/presentation/osk_admin_portal_screen.dart` (L25–160, L370–560), `lib/features/osk_admin/repositories/osk_cloud_multi_tenant_repository.dart` (L280–360, L880–910).
- **Specyfikacja:**
  1. W `OskCloudAuthService`: zastąp lokalne pseudo-sesje (`b2c_local_user`, `local_device`) integracją z `FirebaseAuth.instance` (`signInAnonymously()`, `signInWithEmailAndPassword`, `createUserWithEmailAndPassword`, `linkWithCredential`), zachowując bezpieczny tryb offline dla testów jednostkowych, gdy `FirebaseBootstrap.isAvailable == false`.
  2. W `OskAdminStateService` i `OskAdminPortalScreen`:
     - Zastąp ekran logowania kodem + PIN-em `'2026'` prawdziwym formularzem logowania/rejestracji `FirebaseAuth` (e-mail + hasło) odczytującym przypisane szkoły użytkownika z `collectionGroup('members').where('uid', isEqualTo: uid)`.
     - Usuń `defaultDemoSchoolCode = 'OSK-EXPERT-WAW'`, `defaultDemoPin = '2026'`, `Marek Kowalczyk`, `'OSK Auto-Start'` oraz generator 25 fikcyjnych kursantów z produkcyjnej ścieżki startowej (przenieś helpery testowe wyłącznie do `test/` lub `@visibleForTesting`).
  3. W `OskCloudMultiTenantRepository`: usuń `default_owner` i fallback `'OSK-EXPERT-WAW'`, podepnij `FirebaseOskCloudBackendAdapter` jako domyślny gdy `FirebaseBootstrap.isAvailable`.
  4. Usuń martwy URL `'https://api.naukajazdy-osk.pl/v1'` z `osk_cloud_sync_service.dart:713`.
- **Weryfikacja:** `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/osk_admin/osk_admin_portal_screen_test.dart test/features/osk_admin/osk_cloud_multi_tenant_isolation_test.dart test/features/osk/osk_cloud_sync_merger_test.dart`

---

### PROMPT F04 `[NEON]`: Onboarding Właściciela OSK, Co-Branding z Firestore/Storage i PIN Kiosku `verifySchoolPin`
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`.
- **Kontekst Oszczędności Tokenów:** `lib/features/osk/models/osk_school_branding_model.dart` (L1–350), `lib/features/osk/data/kiosk_exam_registry_store.dart` (L110–190), `lib/features/osk/services/osk_internal_exam_service.dart` (L175–275), `lib/features/osk/presentation/osk_internal_exam_screen.dart` (L270–315).
- **Specyfikacja:**
  1. Dodaj w Panelu OSK kreator „Skonfiguruj swoją szkołę OSK” (wywoływany automatycznie po pierwszej rejestracji właściciela, jeśli nie ma jeszcze `schools/{schoolId}`): nazwa szkoły, NIP, nr ewidencyjny, miasto, adres, telefon, link Google Maps, kolor akcentu, upload logo do `Firebase Storage` (`schools/{schoolId}/branding/logo.png`) oraz obowiązkowe ustawienie własnego 4-cyfrowego PIN-u Kiosku → wywołanie `registerOskSchoolOwner`.
  2. Usuń statyczną listę `OskSchoolBrandingModel.demoProfiles` (`AUTOSTART`, `EXPERT`, `MOTOPL`, `osk-autostart.pl`) i pobieraj branding szkoły z `schools/{schoolId}/public/branding`.
  3. Usuń `KioskStationConfig.defaultPin = '1234'` oraz `hintText: 'Wpisz kod instruktora (domyślnie 1234)'` — podłącz weryfikację PIN-u w Kiosku i `OskInternalExamService` przez Cloud Function `verifySchoolPin` (z czytelnym komunikatem, jeśli PIN szkoły nie został jeszcze ustawiony).
- **Weryfikacja:** `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/osk/osk_school_branding_test.dart test/features/osk/kiosk_exam_station_test.dart test/features/osk/osk_internal_exam_test.dart`

---

### PROMPT F05 `[NEON]`: Serwerowy Generator Voucherów (`issueOskVoucherBatch`) i Bezpieczne Parowanie QR (`createPairingCustomToken`)
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`.
- **Kontekst Oszczędności Tokenów:** `lib/features/osk/services/osk_voucher_service.dart` (L290–350, L610–660, L750–970), `lib/features/osk/presentation/osk_voucher_redeem_sheet.dart` (L650–675), `lib/features/osk/services/osk_cross_device_pairing_service.dart` (L100–145), `lib/features/osk_admin/presentation/views/osk_admin_voucher_generator_view.dart`, `lib/features/osk_admin/presentation/views/osk_sales_proposal_generator_screen.dart` (L135–165, L390–405).
- **Specyfikacja:**
  1. W `OskVoucherService` i `OskAdminVoucherGeneratorView`: podłącz generowanie paczek kodów pod Cloud Function `issueOskVoucherBatch`, usuń `'2026': OSK Partner 2026`, usuń `LocalDemoOskVoucherCloudAdapter` z domyślnej ścieżki produkcyjnej (zostaw wyłącznie jako `@visibleForTesting`) oraz zamień `math.Random(2026)` na `math.Random.secure()`.
  2. W `OskSalesProposalGeneratorScreen`: usuń domyślne `'OSK Auto-Szkoła Marek Wiśniewski'` (puste pole z placeholderem) i generuj realne kody startowe przez `issueOskVoucherBatch` / `createB2bOrder`.
  3. W `OskCrossDevicePairingService`: usuń `_hmacSalt = 'OSK_PAIRING_INTEGRITY_2026_V1'` i podepnij parowanie przez `createPairingCustomToken` + `FirebaseAuth.instance.signInWithCustomToken(...)`.
- **Weryfikacja:** `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/osk/osk_voucher_redeem_test.dart test/features/osk_admin/osk_admin_voucher_generator_test.dart test/features/osk/osk_cross_device_pairing_test.dart`

---

### PROMPT F06 `[NEON]`: Prawdziwa Flota, Instruktorzy i Transakcyjny Grafik Jazd (`instructors` + `schedule` + `bookDrivingSlot`)
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`.
- **Kontekst Oszczędności Tokenów:** `lib/features/osk/services/osk_driving_schedule_booking_service.dart` (L385–470, L825–855), `lib/features/osk/presentation/osk_student_booking_screen.dart` (L155–185), `lib/features/osk_admin/presentation/views/osk_instructor_schedule_view.dart`.
- **Specyfikacja:**
  1. Usuń z `OskDrivingScheduleBookingService` zahardkodowaną listę `defaultInstructors` (`Piotr Nowak`, `Anna Kowalska`, `Karolina Wiśniewska`, tablice `DW 4829X/9102Y/7315K/5504M`), `defaultInstructorPin = '2026'` oraz sztuczne blokowanie terminów `seed == 1 || seed == 5 || seed == 9`.
  2. Dodaj w Panelu OSK zarządzanie instruktorami i pojazdami (`schools/{schoolId}/instructors/{id}`) oraz wystawianie realnych wolnych okienek w `schools/{schoolId}/schedule/{slotId}`.
  3. Podepnij rezerwację i odwoływanie w `OskStudentBookingScreen` pod Cloud Function `bookDrivingSlot` i real-time strumień Firestore (z czystym stanem pustym, gdy szkoła nie wystawiła jeszcze terminów).
- **Weryfikacja:** `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/osk/osk_driving_schedule_booking_test.dart test/features/osk_admin/osk_instructor_schedule_view_test.dart`

---

### PROMPT F07 `[NEON]`: Real-Time Ogłoszenia, Zadania Domowe, Grupy Kursowe i Wskazówki Wykładowcy w Firestore
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`.
- **Kontekst Oszczędności Tokenów:** `lib/features/osk/services/osk_school_announcements_service.dart` (L420–460), `lib/features/osk/services/osk_instructor_assignments_service.dart` (L170–200, L310–385), `lib/features/osk_admin/presentation/views/osk_admin_course_groups_view.dart` (L210–275, L1325–1360), `lib/features/osk_admin/services/osk_lecturer_note_override_service.dart` (L85–175), `lib/features/osk_admin/presentation/views/osk_admin_students_roster_view.dart` (L195–230).
- **Specyfikacja:**
  1. **Ogłoszenia:** usuń `seedDemoAnnouncementsIfEmpty` i `'Marek Kowalczyk (Kierownik OSK)'`; podłącz `schools/{schoolId}/announcements` i `acks/{studentUid}`.
  2. **Zadania domowe:** usuń domyślnego `'Piotra Nowaka'` i sztywne `DateTime(2026, 11, 22)` — podłącz `schools/{schoolId}/students/{studentId}/assignments` w czasie rzeczywistym.
  3. **Grupy kursowe:** usuń `grp_default_b_wieczorowa`, `'Listopad 2026'`, `'B-2026/11 Dzienna'` i `'Kurs Czerwiec 2026'`; podłącz `schools/{schoolId}/groups` i wyliczaj domyślne daty dynamicznie z `DateTime.now()`.
  4. **Wskazówki wykładowcy:** podłącz `schools/{schoolId}/lecturer_notes/{questionId}` z realnym `FieldValue.serverTimestamp()` zamiast `_presetDate = DateTime.utc(2026, 1, 15)`.
- **Weryfikacja:** `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/osk/osk_school_announcements_test.dart test/features/osk/osk_instructor_assignments_test.dart test/features/osk_admin/osk_admin_course_groups_test.dart test/features/osk_admin/osk_lecturer_note_override_test.dart`

---

### PROMPT F08 `[NEON]`: Prawdziwa Karta Kursanta (20 Zadań WORD + Jazdy) i Real-Time Analityka Zdawalności OSK
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`.
- **Kontekst Oszczędności Tokenów:** `lib/features/osk_admin/presentation/views/osk_admin_pass_rate_analytics_view.dart` (L200–390), `lib/features/osk_admin/presentation/widgets/osk_admin_student_detail_drawer.dart` (L245–325, L480–500, L665–680), `lib/features/practical/services/osk_practical_lessons_checklist_service.dart` (L85–130).
- **Specyfikacja:**
  1. Usuń z `OskAdminPassRateAnalyticsView` 22 zahardkodowane rekordy `_RawTopicSeed` — czytaj realny dokument `schools/{schoolId}/analytics/summary` (gdy brak jeszcze prób egzaminacyjnych kursantów, wyświetl czytelny stan pusty z instrukcją).
  2. Usuń z `OskAdminStudentDetailDrawer` pseudolosowy generator `student.id.codeUnits` i datę `DateTime(2026, 11, 22)` — odczytuj realne wyniki modułów i egzaminów z `students/{studentId}/progress/snapshot` oraz `protocols`.
  3. Usuń produkcyjne wywołanie `buildSeedChecklist` z `OskPracticalLessonsChecklistService` i `OskAdminStudentDetailDrawer` — zapisuj i odczytuj realne oceny 20 zadań WORD w `schools/{schoolId}/students/{studentId}/practical/skills_checklist` (domyślnie `0` = nieocenione).
- **Weryfikacja:** `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/osk_admin/osk_admin_pass_rate_analytics_test.dart test/features/osk_admin/osk_admin_student_detail_test.dart test/features/practical/osk_practical_skills_checklist_test.dart`

---

### PROMPT F09 `[NEON]`: Prawdziwe Dane Prawne (`platform_config/legal_entity`), Zamówienia `b2b_orders` i Synchronizacja PRO B2C
- **Status:** `- [x]`
- **Model / Tier `run_workflow`:** **`[NEON]`** → `model="flash"`.
- **Kontekst Oszczędności Tokenów:** `lib/features/osk_admin/services/osk_b2b_order_and_invoicing_service.dart` (L245–295), `lib/features/osk_admin/services/osk_b2b_legal_templates_service.dart` (L1–130), `lib/features/profile/legal/privacy_policy_screen.dart`, `lib/features/profile/legal/terms_of_use_screen.dart`, `lib/features/paywall/services/subscription_service.dart` (L1020–1040, L1315–1335).
- **Specyfikacja:**
  1. Utwórz `PlatformLegalConfigService` czytający `platform_config/legal_entity` z Firestore (z cache offline, w tym `iban` i `blikPhone` do ręcznych płatności B2B). Usuń fikcyjne stałe `'Nauka Jazdy – Platforma Szkoleniowa OSK Sp. z o.o.'`, `'525-299-10-42'`, `'ul. Marszałkowska 84/92, 00-514 Warszawa'` oraz puste wykropkowania `_manualFillPlaceholder` po stronie dostawcy w Umowie RODO art. 28; wyświetl prawdziwe dane Administratora w `PrivacyPolicyScreen` i `TermsOfUseScreen`.
  2. Podłącz składanie zamówienia w `OskB2bOrderAndInvoicingService` do Cloud Function `createB2bOrder` (`b2b_orders/{orderId}`) z jasną instrukcją opłacenia Proformy/Rachunku przelewem bankowym (`iban`) lub BLIK-iem na telefon (`blikPhone`) + tytułem przelewu z numerem zamówienia (bez Stripe/bramek kartowych).
  3. W `SubscriptionService`: przekaż klucz StoreKit 2 / Google Play / RevenueCat z `--dart-define=REVENUECAT_API_KEY=...` / Remote Config oraz podepnij nasłuch `users/{uid}/entitlements/pro` w Firestore, aby zakup PRO B2C (App Store / Google Play) był zsynchronizowany między urządzeniami użytkownika.
- **Weryfikacja:** `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/osk_admin/osk_b2b_order_and_invoicing_test.dart test/features/osk_admin/osk_starostwo_audit_export_test.dart test/features/paywall/osk_voucher_entitlement_test.dart`

---

### PROMPT F10 `[HYDROGEN]`: Zgłoszenia Pytań do Firestore (`question_reports`) + Dynamiczny CDN w Firebase Remote Config
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[HYDROGEN]`** → `model="flash_lite"`.
- **Kontekst Oszczędności Tokenów:** `pubspec.yaml`, `lib/core/services/question_report_service.dart` (L155–230), `lib/core/services/media_preloader_service.dart` (L1–60).
- **Specyfikacja:**
  1. W `QuestionReportService`: usuń prywatny e-mail `'jan.zam2006@gmail.com'` (pobieraj kontakt z `PlatformLegalConfigService` tylko jako fallback informacyjny) i zapisuj zgłoszenia bezpośrednio do `question_reports/{reportId}` w Firestore z `FieldValue.serverTimestamp()`.
  2. Dodaj `firebase_remote_config` (jeśli brak w `pubspec.yaml`) i odczytuj `media_cdn_primary_url` oraz `media_cdn_fallback_url` w `MediaPreloaderService` z bezpiecznym cache/fallbackiem, usuwając twarde uzależnienie od pojedynczego serwera `srv75229.seohost.com.pl`.
- **Weryfikacja:** `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/exam/exam_media_preloader_test.dart`

---

### PROMPT F11 `[HYDROGEN]`: Ukrycie „Live Demo” z Produkcyjnego UI (Remote Config Flag) i Czyste Stany Puste OSK
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[HYDROGEN]`** → `model="flash_lite"`.
- **Kontekst Oszczędności Tokenów:** `lib/features/profile/presentation/profile_screen.dart` (L1725–1750), `lib/features/osk_admin/presentation/osk_admin_portal_screen.dart` (L380–415), `lib/features/osk_admin/presentation/osk_b2b_landing_page_screen.dart` (L450–480), `lib/features/osk_admin/presentation/osk_b2b_sales_pitch_demo_screen.dart` (L220–280).
- **Specyfikacja:**
  1. Ukryj przyciski „Live Demo (25 kursantów)” i etykiety `i Live Demo` na produkcji za flagą Remote Config `enable_b2b_demo_preview` (domyślnie `false`), zastępując je w `ProfileScreen` i na ekranie logowania `/osk-admin` czytelnym CTA *„Zaloguj się lub zarejestruj swój OSK”*.
  2. Upewnij się, że puste widoki nowej szkoły (0 kursantów, 0 instruktorów, 0 grup, 0 ogłoszeń, 0 analityki) wyświetlają estetyczne, akcyjne karty *empty state* prowadzące właściciela krok po kroku do wypełnienia pierwszych danych.
- **Weryfikacja:** `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub test/features/profile/profile_screen_organization_test.dart test/features/osk_admin/osk_b2b_landing_page_test.dart`

---

### PROMPT F12 `[CARBON]`: 🏆 Końcowy Audyt Zero-Demo (CI Guard), Pełne Testy i Budowa Release
- **Status:** `- [ ]`
- **Model / Tier `run_workflow`:** **`[CARBON]`** → `model="pro"`.
- **Kontekst Oszczędności Tokenów:** `docs/CODE_MAP.md`, `docs/FIREBASE_PRODUCTION_MIGRATION_CHECKLIST.md`.
- **Specyfikacja:**
  1. Utwórz test strażniczy `test/core/zero_demo_data_guard_test.dart` skanujący `lib/` i gwarantujący brak w kodzie produkcyjnym zakazanych ciągów demo (`OSK-EXPERT-WAW`, `525-299-10-42`, `Marszałkowska 84/92`, `jan.zam2006@gmail.com`, `DW 4829X`, `osk-autostart.pl`, `defaultPin = '1234'`, `defaultDemoPin = '2026'`, `OSK_PAIRING_INTEGRITY_2026_V1`).
  2. Odhacz wszystkie ukończone punkty w `docs/FIREBASE_PRODUCTION_MIGRATION_CHECKLIST.md` (z wyjątkiem Kroku 0 zależnego od prywatnych kluczy użytkownika, jeśli `firebase_options.dart` nie zostało jeszcze wygenerowane).
  3. Uruchom `flutter analyze`, `flutter test --no-pub` (100% PASS) oraz `flutter build web --release`.
- **Weryfikacja:** `export PATH="$HOME/flutter/bin:$PATH" && flutter analyze && flutter test --no-pub && flutter build web --release`

---

## 5. Gotowy Prompt `/run-workflow` do Automatycznego Wykonania Kolejki F01–F12

Gdy będziesz gotowy (najlepiej zaraz po uruchomieniu `flutterfire configure` z Kroku 0 — albo nawet przed nim, bo testy i fallbacki działają też bez kluczy), wklej w czacie:

```text
/run-workflow Napisz i uruchom sekwencyjny skrypt workflow (max_concurrency=1) realizujący kolejkę Zero-Demo Firebase z `docs/FIREBASE_ZERO_DEMO_EXECUTION_PLAN.md` (Prompty F01–F12) z routingiem `[CARBON] -> "pro"`, `[NEON] -> "flash"`, `[HYDROGEN] -> "flash_lite"`, Auto-Tier Escalation (`flash_lite -> flash -> pro`, stop po 2 błędach `pro` z rzędu bez limitu) oraz Auto-Resume co 15 minut (`asyncio.sleep(900)`) przy limicie 5-godzinnym. Przed pętlą zrób bezpieczny commit bazowy, przed każdym zadaniem sprawdź czysty `git status --porcelain` (czyszczenie przez `git checkout -- . && git clean -fd -e .agents/skills`), dla `PROMPT F01` obowiązkowo deleguj `firestore.rules` do `firestore-rules-author`, a po każdym zadaniu zweryfikuj `flutter analyze`, testy, wpis w `docs/CODE_MAP.md`, oba `[x]` w `docs/FIREBASE_ZERO_DEMO_EXECUTION_PLAN.md` i commit `Firebase: ukończono zadanie <FNN>`.
```
