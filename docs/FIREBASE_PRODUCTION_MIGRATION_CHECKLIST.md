# 🔥 Lista Danych Demo i „Magic Values” do Przeniesienia do Firebase (Zero-Demo Production Checklist)

> **Cel dokumentu:** Wskazanie każdego miejsca w kodzie `nauka_jazdy`, w którym nadal zaszyte są przykładowe dane, sztywne PIN-y, fikcyjni instruktorzy/kursanci, syntetyczne statystyki lub lokalny zapis `SharedPreferences`, które sprawiają, że aplikacja zachowuje się jak demo zamiast w 100% produkcyjnego systemu SaaS/B2C.
> Każdy punkt zawiera dokładną ścieżkę pliku, linie kodu oraz docelowe miejsce w ekosystemie **Firebase** (`Auth`, `Firestore`, `Cloud Functions`, `Remote Config`, `Storage`).

---

## 1. Infrastruktura Startowa Firebase (Dlaczego aplikacja wpada dziś w tryb lokalny)

- [ ] **1.1. Brak wygenerowanych plików projektu Firebase (`FirebaseOptions`)**
  - **Gdzie w kodzie:**
    - Brak plików: `.firebaserc`, `lib/firebase_options.dart`, `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`.
    - [firebase_bootstrap.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/core/services/firebase_bootstrap.dart#L37-L49) — wywołuje `Firebase.initializeApp(options: options)` bez `DefaultFirebaseOptions.currentPlatform`, co na Web/Desktop i bez plików mobilnych zwraca `false` i przełącza wszystkie serwisy na lokalne adaptery `SharedPreferences`.
  - **Co wdrożyć w Firebase:**
    - Wykonać `flutterfire configure` dla docelowego projektu produkcyjnego Firebase.
    - Przekazać `options: DefaultFirebaseOptions.currentPlatform` w `lib/main.dart`.
    - Ustawić sekret `GEMINI_API_KEY` w Google Secret Manager dla funkcji `askAiInstructor` ([functions/src/index.ts](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/functions/src/index.ts#L10)).

---

## 2. Uwierzytelnianie, PIN-y i Sesje (`Firebase Auth` + `Cloud Functions`)

- [x] **2.1. Sztywne PIN-y instruktorskie (`'2026'` oraz `'1234'`) zaszyte w kodzie klienta**
  - **Gdzie w kodzie:**
    - [osk_admin_state_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/services/osk_admin_state_service.dart#L870-L871) oraz [osk_admin_portal_screen.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/presentation/osk_admin_portal_screen.dart#L543) — `defaultDemoPin = '2026'` (wraz z podpowiedzią w polu tekstowym `Domyślny PIN testowy: 2026`).
    - [kiosk_exam_registry_store.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk/data/kiosk_exam_registry_store.dart#L116), [osk_internal_exam_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk/services/osk_internal_exam_service.dart#L194-L258) oraz [osk_internal_exam_screen.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk/presentation/osk_internal_exam_screen.dart#L281) — `KioskStationConfig.defaultPin = '1234'` (oraz `hintText: 'Wpisz kod instruktora (domyślnie 1234)'` pozwalający każdemu kursantowi odblokować egzamin wewnętrzny!).
    - [osk_driving_schedule_booking_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk/services/osk_driving_schedule_booking_service.dart#L389) oraz [osk_student_booking_screen.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk/presentation/osk_student_booking_screen.dart#L168) — `defaultInstructorPin = '2026'` (ręczne ominięcie bramki Przepustki do Auta).
  - **Co zagnieździć w Firebase:**
    - Zastąpić logowanie kodem + PIN-em w `/osk-admin` prawdziwym **Firebase Authentication** (`Email/Password` + opcjonalnie `Google/Apple`) powiązanym z rolą w `schools/{schoolId}/members/{uid}`.
    - Indywidualny PIN stanowiska Kiosk / ręcznego odblokowania przechowywać jako skrót `kioskPinSha256` w dokumencie `schools/{schoolId}/settings/security` (ustawiany obowiązkowo przez właściciela OSK przy pierwszym logowaniu) i weryfikować funkcją Cloud Function `verifySchoolPin` — całkowite usunięcie `'1234'` i `'2026'`.

- [x] **2.2. Lokalne pseudo-sesje kursanta i parowanie urządzeń ze stałą solą w kliencie**
  - **Gdzie w kodzie:**
    - [osk_cloud_auth_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk/services/osk_cloud_auth_service.dart#L94-L181) — `userId: 'b2c_local_user'`, `deviceId: 'local_device'`, lokalne tokeny sesji w `SharedPreferences`.
    - [osk_cloud_sync_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk/services/osk_cloud_sync_service.dart#L713) — nieistniejący endpoint `https://api.naukajazdy-osk.pl/v1` w `RestJsonOskCloudBackendAdapter`.
    - [osk_cross_device_pairing_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk/services/osk_cross_device_pairing_service.dart#L114) — stała sól `_hmacSalt = 'OSK_PAIRING_INTEGRITY_2026_V1'` zaszyta w kodzie klienta.
  - **Co zagnieździć w Firebase:**
    - Oprzeć `OskCloudAuthService` o prawdziwe `FirebaseAuth.instance` (`signInAnonymously()` na starcie B2C z możliwością podpięcia konta `linkWithCredential`, aby `uid` był trwały i unikalny).
    - Parowanie Telefon ↔ Laptop oprzeć o krótkotrwałe bilety jednorazowe w kolekcji Firestore `pairing_tickets/{ticketId}` (`expiresAt` = 5 min) obsługiwane przez Cloud Function `createPairingCustomToken` (`admin.auth().createCustomToken(uid)`).

---

## 3. Fikcyjne Szkoły, Kursanci, Instruktorzy, Samochody i Vouchery (`Cloud Firestore` + `Cloud Functions`)

- [x] **3.1. Domyślna szkoła `OSK-EXPERT-WAW`, 25 fikcyjnych kursantów i przyciski „Live Demo”**
  - **Gdzie w kodzie:**
    - [osk_admin_state_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/services/osk_admin_state_service.dart#L423-L871) — `defaultDemoSchoolCode = 'OSK-EXPERT-WAW'`, `leadInstructorName: 'Marek Kowalczyk'`, fallback `'OSK Auto-Start'`, generator 25 fikcyjnych kursantów, fikcyjne vouchery `buildDefaultVoucherRecords`, `defaultDemoInstructors`.
    - [osk_cloud_multi_tenant_repository.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/repositories/osk_cloud_multi_tenant_repository.dart#L296-L894) — `ownerAccountId = 'default_owner'`, fallback `'OSK-EXPERT-WAW'` i `LocalSharedStorageOskCloudAdapter`.
    - Przyciski i opisy Live Demo w UI: [osk_admin_portal_screen.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/presentation/osk_admin_portal_screen.dart#L384-L405), [osk_b2b_landing_page_screen.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/presentation/osk_b2b_landing_page_screen.dart#L83-L92), [osk_b2b_sales_pitch_demo_screen.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/presentation/osk_b2b_sales_pitch_demo_screen.dart#L228-L276), [profile_screen.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/profile/presentation/profile_screen.dart#L1735).
  - **Co zagnieździć w Firebase:**
    - `OskAdminState.initial()` musi startować z pustym stanem i pobierać profil szkoły wyłącznie z `schools/{schoolId}` oraz listę kursantów ze strumienia `schools/{schoolId}/students` po autoryzacji w `FirebaseAuth`.
    - Usunąć z produkcyjnego kodu klienta generator 25 fikcyjnych kursantów (jeśli na `/dla-szkol-jazdy` ma istnieć publiczny podgląd handlowy, powinien czytać odizolowany dokument tylko-do-odczytu `public_b2b_showcase/sample_school` w Firestore sterowany flagą **Firebase Remote Config** `enable_b2b_demo_preview`).

- [x] **3.2. Katalog fikcyjnych szkół Co-Brandingu (`demoProfiles`) i lokalne generowanie voucherów**
  - **Gdzie w kodzie:**
    - [osk_school_branding_model.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk/models/osk_school_branding_model.dart#L286-L345) — `OskSchoolBrandingModel.demoProfiles` (`OSK Auto-Start Szkolenie Kierowców`, `biuro@osk-autostart.pl`, `mgr inż. Piotr Nowak`, `https://g.page/r/osk-autostart-wroclaw/review`, `OSK Expert Prawo Jazdy`, `kontakt@oskexpert.krakow.pl`, `MOTOPL` itd.).
    - [osk_voucher_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk/services/osk_voucher_service.dart#L293-L965) — `'2026': OskSchoolMetadata(schoolName: 'OSK Partner 2026')`, `LocalDemoOskVoucherCloudAdapter` oraz klienckie generowanie kodów (`generateBatchVoucherCode`), które **nie zapisuje kodów w Firestore**, przez co Cloud Function `redeemOskVoucher` ich nie aktywuje!
    - [osk_sales_proposal_generator_screen.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/presentation/views/osk_sales_proposal_generator_screen.dart#L142-L153) — domyślna nazwa `'OSK Auto-Szkoła Marek Wiśniewski'` i lokalne generowanie 10 kodów bez zapisu w bazie.
    - [osk_voucher_redeem_sheet.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk/presentation/osk_voucher_redeem_sheet.dart#L661) — stałe ziarno losowości `math.Random(2026)`.
  - **Co zagnieździć w Firebase:**
    - Dodać Cloud Function `issueOskVoucherBatch` (dostępną dla właściciela szkoły `owner` w ramach opłaconej puli `availableVouchersCount` w `schools/{schoolId}` oraz dla super-admina platformy przy generowaniu oferty handlowej 10 kodów), która tworzy dokumenty `schools/{schoolId}/vouchers/{voucherId}` z `codeHash` w Firestore i zwraca kody do druku PDF/QR.
    - Usunąć `demoProfiles` i `OSK Partner 2026`; branding szkoły (`logoUrl` z **Firebase Storage**, kolory, telefon, link Google Maps) pobierać z `schools/{schoolId}/public/branding` w chwili realizacji vouchera.

- [x] **3.3. Fikcyjni instruktorzy, auta i sztucznie blokowane godziny w rezerwacji jazd**
  - **Gdzie w kodzie:**
    - [osk_driving_schedule_booking_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk/services/osk_driving_schedule_booking_service.dart#L415-L464) — stała lista `defaultInstructors`: `'Piotr Nowak'` (`Hyundai i20`, `DW 4829X`), `'Anna Kowalska'` (`Toyota Yaris IV`, `DW 9102Y`), `'DW 7315K'`, `'Karolina Wiśniewska'` (`Toyota Yaris Hybrid`, `DW 5504M`).
    - [osk_driving_schedule_booking_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk/services/osk_driving_schedule_booking_service.dart#L837-L841) — deterministyczna formuła `return seed == 1 || seed == 5 || seed == 9;` udająca, że wybrane terminy w grafiku są już zajęte przez innych kursantów!
  - **Co zagnieździć w Firebase:**
    - Kolekcja instruktorów i pojazdów szkoły: `schools/{schoolId}/instructors/{instructorUid}` (`displayName`, `carModel`, `plateNumber`, `categories`, `active`).
    - Prawdziwy grafik i rezerwacje na kolekcji `schools/{schoolId}/schedule/{slotId}` (już ujętej w `firestore.rules`!) + Cloud Function `bookDrivingSlot` w transakcji `db.runTransaction(...)` weryfikująca wolny termin, limit `30h` kursanta oraz posiadanie Przepustki do Auta.

---

## 4. Komunikacja OSK ↔ Kursant i Syntetyczna Analityka (`Cloud Firestore`)

- [x] **4.1. Przykładowe ogłoszenia szkoły (`seedDemoAnnouncementsIfEmpty`)**
  - **Gdzie w kodzie:**
    - [osk_school_announcements_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk/services/osk_school_announcements_service.dart#L200-L445) — metoda `seedDemoAnnouncementsIfEmpty` wstrzykująca do `SharedPreferences` zmyślone ogłoszenia podpisane jako `'Marek Kowalczyk (Kierownik OSK)'`.
  - **Co zagnieździć w Firebase:**
    - Kolekcja `schools/{schoolId}/announcements/{announcementId}` (pola: `title`, `body`, `type`, `targetGroupId`, `authorUid`, `authorName`, `createdAt`) oraz podkolekcja potwierdzeń zapoznania `schools/{schoolId}/announcements/{announcementId}/acks/{studentUid}` (`readAt: serverTimestamp()`). Gdy brak ogłoszeń — wyświetlać czysty stan pusty (*„Brak komunikatów z Twojej szkoły”*).

- [x] **4.2. Lokalne zadania domowe od `'Piotra Nowaka'` i sztywne daty `Listopad 2026`**
  - **Gdzie w kodzie:**
    - [osk_instructor_assignments_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk/services/osk_instructor_assignments_service.dart#L174-L378) — domyślny `instructorName = 'Piotr Nowak'`, sztywne daty `DateTime(2026, 11, 22, 12)` / `DateTime(2026, 11, 23, 18)` i zapis wyłącznie w lokalnym `SharedPreferences`.
  - **Co zagnieździć w Firebase:**
    - Kolekcja `schools/{schoolId}/students/{studentId}/assignments/{assignmentId}` synchronizowana w czasie rzeczywistym między Panelem Instruktora a telefonem kursanta (`assignedByUid`, `assignedByName` z profilu instruktora, `dueAt`, `status`, `completedAt`, `scorePercent`).

- [x] **4.3. Zaszyte grupy kursowe (`Listopad 2026` / `Czerwiec 2026`)**
  - **Gdzie w kodzie:**
    - [osk_admin_course_groups_view.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/presentation/views/osk_admin_course_groups_view.dart#L213-L267) i `#L1330-L1352` — domyślna grupa `'grp_default_b_wieczorowa'` (`'Kurs Kat. B – Grupa Wieczorowa (Listopad 2026)'`) i sztywne `DateTime(2026, 11, 2)` / `DateTime(2026, 11, 23)`.
    - [osk_admin_students_roster_view.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/presentation/views/osk_admin_students_roster_view.dart#L198-L224), [osk_admin_bulk_import_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/services/osk_admin_bulk_import_service.dart#L170-L193) (`'B-2026/11 Dzienna'`) oraz [osk_admin_voucher_generator_view.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/presentation/views/osk_admin_voucher_generator_view.dart#L115) (`'Kurs Czerwiec 2026'`).
  - **Co zagnieździć w Firebase:**
    - Kolekcja `schools/{schoolId}/groups/{groupId}` (harmonogram 15×2h wykładów, wykładowca, kategoria, lista przypisanych kursantów), a domyślne daty w formularzach tworzenia wyliczać dynamicznie z `DateTime.now()`.

- [x] **4.4. Zmyślona mapa cieplna zdawalności szkoły (`_RawTopicSeed`) oraz zmyślone oceny w Karcie Kursanta (`seed`)**
  - **Gdzie w kodzie:**
    - [osk_admin_pass_rate_analytics_view.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/presentation/views/osk_admin_pass_rate_analytics_view.dart#L206-L385) — 22 zahardkodowane rekordy `_RawTopicSeed` generujące sztuczne procenty błędów działów i Top 10 najtrudniejszych pytań.
    - [osk_admin_student_detail_drawer.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/presentation/widgets/osk_admin_student_detail_drawer.dart#L252-L316) i `#L490, #L671` — pseudolosowy generator z `student.id.codeUnits` wymyślający wyniki quizów modułowych (`quizScore`), daty wokół `DateTime(2026, 11, 22)` oraz wywołanie `buildSeedChecklist`.
    - [osk_practical_lessons_checklist_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/practical/services/osk_practical_lessons_checklist_service.dart#L93-L120) — `buildSeedChecklist` wypełniający sztucznymi ocenami `1..3` kartę 20 obowiązkowych zadań egzaminacyjnych WORD, gdy brak danych!
  - **Co zagnieździć w Firebase:**
    - **Karta Kursanta i 20 zadań WORD:** czytać wyłącznie realny dokument `schools/{schoolId}/students/{studentId}/progress/snapshot` oraz `schools/{schoolId}/students/{studentId}/practical/skills_checklist` + `driving_lessons/{lessonId}`. Dla nowego kursanta wszystkie nieprzećwiczone pozycje muszą mieć wartość `0` (*„Jeszcze nie oceniono”*).
    - **Analityka Zdawalności OSK:** agregować realne statystyki kursantów szkoły do dokumentu `schools/{schoolId}/analytics/summary` (przez trigger Cloud Function `onDocumentWritten('schools/{schoolId}/students/{studentId}/progress/snapshot')` oraz `protocols/{protocolId}`). Gdy szkoła nie ma jeszcze rozwiązanych testów — wyświetlać czytelny empty state.

- [x] **4.5. Wskazówki wykładowcy OSK zapisywane tylko lokalnie na komputerze wykładowcy**
  - **Gdzie w kodzie:**
    - [osk_lecturer_note_override_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/services/osk_lecturer_note_override_service.dart#L93-L167) — własne komentarze wykładowcy do pytań zapisują się tylko w lokalnym `SharedPreferences` (oraz mają sztywną datę `_presetDate = DateTime.utc(2026, 1, 15)`).
  - **Co zagnieździć w Firebase:**
    - Kolekcja `schools/{schoolId}/lecturer_notes/{officialQuestionId}` w Firestore — dzięki czemu wskazówka dopisana przez wykładowcę na laptopie w biurze natychmiast pojawia się na telefonach wszystkich kursantów tej szkoły pod danym pytaniem.

---

## 5. Dane Prawne, Zamówienia B2B, Płatności B2C i Media (`Firestore` + `Cloud Functions` + `Remote Config` + `Storage`)

- [x] **5.1. Fikcyjna spółka, NIP i adres na fakturach/proformach B2B oraz wykropkowane umowy RODO (KRYTYCZNE PRAWNE)**
  - **Gdzie w kodzie:**
    - [osk_b2b_order_and_invoicing_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/services/osk_b2b_order_and_invoicing_service.dart#L251-L258) — fikcyjne dane sprzedawcy:
      - `platformPublisherName = 'Nauka Jazdy – Platforma Szkoleniowa OSK Sp. z o.o.'`
      - `platformPublisherNip = '525-299-10-42'`
      - `platformPublisherAddress = 'ul. Marszałkowska 84/92, 00-514 Warszawa'`
      - Zamówienia B2B zapisywane są wyłącznie lokalnie w `SharedPreferences` (`osk_b2b_orders_history_v1`), bez wysyłki do właściciela platformy i bez bramki płatności.
    - [osk_b2b_legal_templates_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/osk_admin/services/osk_b2b_legal_templates_service.dart#L14-L118) — `_manualFillPlaceholder = '........................'` w miejscu danych Podmiotu Przetwarzającego (dostawcy aplikacji) w Umowie Powierzenia RODO art. 28.
    - [privacy_policy_screen.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/profile/legal/privacy_policy_screen.dart) & [terms_of_use_screen.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/profile/legal/terms_of_use_screen.dart) — brak pełnych danych identyfikacyjnych Administratora Danych / Usługodawcy.
  - **Co zagnieździć w Firebase:**
    - Dokument publiczny tylko-do-odczytu `platform_config/legal_entity` w Firestore (lub **Firebase Remote Config**) przechowujący prawdziwe dane właściciela platformy (Działalność Nierejestrowana / JDG, adres, numer konta IBAN, numer telefonu BLIK, e-mail kontaktowy i RODO), automatycznie podstawiane w Polityce Prywatności, Regulaminie, Proformie/Rachunku oraz Umowie RODO.
    - Kolekcja `b2b_orders/{orderId}` obsługiwana przez Cloud Function `createB2bOrder` (status `'pending_transfer'` z danymi do przelewu/BLIKa na Proformie) oraz funkcję `approveB2bOrder` dla administratora platformy, która po zaksięgowaniu przelewu/BLIKa automatycznie zakłada `schools/{schoolId}` i zasila pulę `availableVouchersCount`.

- [x] **5.2. Klucz API i serwerowa weryfikacja subskrypcji B2C (`SubscriptionService`)**
  - **Gdzie w kodzie:**
    - [subscription_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/features/paywall/services/subscription_service.dart#L1021-L1323) — `const StoreKitRevenueCatGatewayAdapter()` wywoływany bez produkcyjnego klucza `revenueCatApiKey`, z lokalnym stanem uprawnień w `SharedPreferences`.
  - **Co zagnieździć w Firebase:**
    - Przekazywać klucz publiczny SDK przez `--dart-define` / Remote Config, a status PRO zapisywać po stronie serwera w `users/{uid}/entitlements/pro` przez webhook StoreKit 2 / Google Play / RevenueCat w Cloud Functions (ochrona przed lokalną manipulacją `SharedPreferences` i synchronizacja zakupu między urządzeniami kursanta B2C).

- [x] **5.3. Zgłoszenia błędów w pytaniach na prywatny Gmail i pojedynczy serwer mediów `seohost.com.pl`**
  - **Gdzie w kodzie:**
    - [question_report_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/core/services/question_report_service.dart#L160-L197) — prywatny e-mail `supportEmail = 'jan.zam2006@gmail.com'` zaszyty w kodzie klienta, wysyłka przez `mailto:` i lokalna lista w `SharedPreferences`.
    - [media_preloader_service.dart](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/lib/core/services/media_preloader_service.dart#L30-L35) — zaszyty adres pojedynczego serwera `'https://srv75229.seohost.com.pl/'`.
  - **Co zagnieździć w Firebase:**
    - **Zgłoszenia pytań:** zapis bezpośrednio do kolekcji Firestore `question_reports/{reportId}` (`questionId`, `issueType`, `comment`, `uid`, `appVersion`, `createdAt: request.time` z walidacją anty-spamową w `firestore.rules`).
    - **Media wideo/zdjęcia pytań:** wgrać paczkę mediów do **Firebase Storage** (lub Cloudflare R2 przed CDN), a adresy `media_cdn_primary_url` oraz `media_cdn_fallback_url` pobierać przy starcie z **Firebase Remote Config** (możliwość przełączenia CDN w 10 sekund bez aktualizacji w App Store / Google Play).

---

## 6. Podsumowanie Docelowych Kolekcji Firestore do Dodania / Rozszerzenia

Poza kolekcjami już utworzonymi w [FIRESTORE_SCHEMA.md](file:///Users/janzamojski/Desktop/MojeProjekty/naukaJazdy/nauka_jazdy/docs/FIRESTORE_SCHEMA.md) (`schools`, `members`, `students`, `progress/snapshot`, `vouchers`, `study_logs`, `protocols`, `schedule`), do całkowitego wyeliminowania danych przykładowych wymagane są:

| Nowa kolekcja / dokument w Firebase | Co zastępuje (usuwa z kodu lokalnego) |
| :--- | :--- |
| `platform_config/legal_entity` (+ Remote Config) | Fikcyjną spółkę `Sp. z o.o.`, NIP `525-299-10-42`, `ul. Marszałkowską`, wykropkowania `........` w RODO, `jan.zam2006@gmail.com` i stały URL `seohost.com.pl` |
| `b2b_orders/{orderId}` (+ Cloud Function `createB2bOrder`) | Lokalną historię zamówień B2B w `SharedPreferences` i ręczne zakładanie szkół |
| `users/{uid}/entitlements/pro` (+ webhook IAP) | Wyłącznie lokalny stan subskrypcji B2C i brak synchronizacji zakupów między urządzeniami |
| `pairing_tickets/{ticketId}` (+ Cloud Function) | Zaszytą w kliencie sól `_hmacSalt = 'OSK_PAIRING_INTEGRITY_2026_V1'` i pseudo-sesje `b2c_local_user` |
| `question_reports/{reportId}` | Otwieranie klienta poczty `mailto:jan.zam2006@gmail.com` przy zgłaszaniu błędu w pytaniu |
| `schools/{schoolId}/settings/security` (`kioskPinSha256`) | Domyślne PIN-y `'1234'` oraz `'2026'` zaszyte w kodzie aplikacji |
| `schools/{schoolId}/public/branding` (+ Storage na logo) | Statyczną listę `OskSchoolBrandingModel.demoProfiles` (`AUTOSTART`, `EXPERT`, `MOTOPL`) i `OSK Partner 2026` |
| `schools/{schoolId}/instructors/{instructorUid}` | Fikcyjnych instruktorów (`Piotr Nowak`, `Anna Kowalska`, `Karolina Wiśniewska`) i tablice `DW ...` |
| `schools/{schoolId}/groups/{groupId}` | Zaszyte grupy `'Listopad 2026'` / `'Czerwiec 2026'` / `'B-2026/11 Dzienna'` |
| `schools/{schoolId}/announcements/{announcementId}` (+ `acks`) | Metodę `seedDemoAnnouncementsIfEmpty` i komunikaty od `'Marka Kowalczyka'` |
| `schools/{schoolId}/students/{studentId}/assignments/{id}` | Lokalne zadania domowe od `'Piotra Nowaka'` ze sztywną datą `22.11.2026` |
| `schools/{schoolId}/students/{studentId}/practical/skills_checklist` & `driving_lessons/{id}` | Generator `buildSeedChecklist` i pseudolosowe oceny w Karcie Rentgena Kursanta |
| `schools/{schoolId}/lecturer_notes/{questionId}` | Lokalne notatki wykładowcy w `SharedPreferences` niedostępne na telefonach kursantów |
| `schools/{schoolId}/analytics/summary` (+ trigger CF) | 22 zahardkodowane rekordy `_RawTopicSeed` w Analityce Zdawalności OSK |
| Cloud Function `issueOskVoucherBatch` | Klienckie generowanie kodów voucherów bez ich rejestracji w `schools/{schoolId}/vouchers` |

---

## 7. Elementy Zweryfikowane jako Prawidłowe Dane Domenowe (NIE usuwać!)

Poniższe wystąpienia zostały sprawdzone i **nie są** danymi demo — stanowią właściwą zawartość merytoryczną lub testową:
1. Oznaczenia roku **`2026`** w podstawach prawnych (`PoRD 2026`, wytyczne `ERC 2026`, roczniki generacji aut egzaminacyjnych WORD `2020–2026`).
2. Oficjalna baza `assets/DANE1.csv` (`3549` pytań Ministerstwa Infrastruktury), `assets/road_signs_pl.json` + `assets/signs_png/` (`418` znaków) oraz `22` moduły wykładów `OskCourseCurriculumCatalog`.
3. Opcjonalne parametry `int? drawSeed` / `int? quizSeed` w symulatorach placu i kontrolek — w aplikacji produkcyjnej przyjmują `null` (prawdziwy `math.Random()`), a służą wyłącznie deterministycznym testom automatycznym.
