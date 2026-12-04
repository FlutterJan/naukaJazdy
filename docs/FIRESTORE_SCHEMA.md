# Cloud Firestore Schema & Multi-Tenant RBAC (`nauka_jazdy` B2B OSK)

Dokument definiuje produkcyjną strukturę kolekcji Cloud Firestore dla modułu B2B OSK, synchronizacji postępów kursantów (`OskCloudSyncService`), panelu administracyjnego (`OskAdminStateService`) oraz niezmiennego rejestru czasu nauki wymaganego przez **art. 23 ustawy Prawo o ruchu drogowym (PoRD)**.

---

## 1. Zasady ogólne i izolacja najemców (`schoolId`)

1. **Ścisła izolacja międzyszkolna (`Multi-Tenancy`):** wszystkie dane operacyjne OSK są zagnieżdżone pod `schools/{schoolId}`. Żaden użytkownik nie ma dostępu (odczytu ani zapisu) do dokumentów szkoły, w której nie posiada aktywnego dokumentu członkostwa `schools/{schoolId}/members/{uid}` z polem `active == true` (jedyny wyjątek to publiczny dokument co-brandingu `schools/{schoolId}/public/branding` dla odczytu `get`).
2. **Domyślna blokada (`Default Deny`):** każda ścieżka nieujęta jawnie w `firestore.rules` jest zablokowana (`allow read, write: if false`).
3. **Brak zaufania do klienta w operacjach krytycznych:**
   - Tworzenie, realizacja i unieważnianie voucherów (`vouchers`), składanie/zatwierdzanie zamówień B2B (`b2b_orders`), zapisywanie uprawnień B2C (`users/{uid}/entitlements`), weryfikacja i zapis PIN-u (`settings/security`), bilety parowania (`pairing_tickets`) oraz agregacja analityki (`analytics/summary`) odbywają się wyłącznie po stronie serwera (Cloud Functions v2 / Firebase Admin SDK).
   - Użytkownik nie może samodzielnie zmienić swojej roli ani flagi `active` w `members/{uid}`.
   - Dziennik czasu nauki (`study_logs`) oraz protokoły (`protocols`) są niezmienne (append-only) i wymagają serwerowego znacznika czasu `request.time`.
   - Dla płatności B2B obowiązują wyłącznie **przelew bankowy (`iban`) i BLIK na telefon (`blikPhone`)** z `platform_config/legal_entity` (bez integracji Stripe).

---

## 2. Struktura kolekcji i pól

### 2.1 `schools/{schoolId}`
Dane główne Ośrodka Szkolenia Kierowców, branding oraz ustawienia rozliczeniowe B2B (zgodne z `OskAdminSchoolProfile`).

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `schoolId` | `string` | Tak | Identyfikator dokumentu (`== schoolId`) |
| `schoolCode` | `string` | Tak | Kod szkoły OSK (np. `OSK-WAW-01`) |
| `schoolName` | `string` | Tak | Pełna nazwa OSK |
| `registryNumber` | `string` | Tak | Numer ewidencyjny OSK w Starostwie |
| `nip` | `string` | Tak | Numer NIP (10 cyfr) |
| `city` | `string` | Tak | Miasto siedziby OSK |
| `address` | `string` | Tak | Adres szkoły |
| `leadInstructorName` | `string` | Tak | Kierownik / instruktor prowadzący |
| `wordCenterName` | `string` | Tak | Przypisany ośrodek WORD |
| `accentColorHex` | `int` | Tak | Kolor akcentu brandingu (ARGB int) |
| `b2bPlan` | `string` | Tak | `'starter' \| 'pro' \| 'enterprise'` |
| `availableVouchersCount` | `int` | Tak | Liczba dostępnych voucherów (`>= 0`) |
| `totalVouchersPool` | `int` | Tak | Całkowita pula voucherów (`>= 0`) |
| `billingEmail` | `string` | Nie | Adres e-mail do faktur B2B |
| `createdAt` | `timestamp` | Tak | Data utworzenia rekordu |
| `updatedAt` | `timestamp` | Tak | Data ostatniej aktualizacji |

---

### 2.2 `schools/{schoolId}/members/{uid}`
Rejestr ról RBAC użytkowników przypisanych do danej szkoły. Klucz dokumentu `uid` musi odpowiadać `request.auth.uid`.

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `uid` | `string` | Tak | UID użytkownika Firebase Auth (`== uid`) |
| `role` | `string` | Tak | `'owner' \| 'instructor' \| 'student'` |
| `assignedInstructorId` | `string \| null` | Nie | UID instruktora prowadzącego (dla `role == 'student'`) |
| `active` | `bool` | Tak | Czy konto członkowskie jest aktywne |
| `displayName` | `string` | Nie | Imię i nazwisko do wyświetlania |
| `email` | `string` | Nie | Adres e-mail członka |
| `createdAt` | `timestamp` | Tak | Data dodania do szkoły |
| `updatedAt` | `timestamp` | Tak | Data ostatniej modyfikacji |

---

### 2.3 `schools/{schoolId}/students/{studentId}`
Karta kursanta w szkole jazdy (zgodna z `OskAdminStudentRecord`). Klucz `studentId` odpowiada UID kursanta w Firebase Auth po powiązaniu konta.

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `studentId` | `string` | Tak | Identyfikator kursanta (`== studentId`) |
| `fullName` | `string` | Tak | Imię i nazwisko kursanta |
| `pkkNumber` | `string` | Tak | Numer Profilu Kandydata na Kierowcę (20 cyfr) |
| `phone` | `string` | Tak | Numer telefonu |
| `email` | `string` | Tak | Adres e-mail |
| `languageCode` | `string` | Tak | `'PL' \| 'EN' \| 'DE' \| 'UA'` |
| `licenseCategory` | `string` | Tak | `'A' \| 'A1' \| 'A2' \| 'AM' \| 'B' \| 'B+E' \| 'C' \| 'C+E' \| 'D' \| 'T'` |
| `groupName` | `string` | Tak | Nazwa grupy szkoleniowej |
| `assignedInstructorId` | `string` | Tak | UID przypisanego instruktora |
| `examReadiness` | `int` | Tak | Gotowość egzaminacyjna w % (`0..100`) |
| `completedModules` | `int` | Tak | Liczba ukończonych modułów (`>= 0`) |
| `totalModules` | `int` | Tak | Łączna liczba modułów (`> 0`) |
| `studyHoursCompleted` | `number` | Tak | Zrealizowane godziny teorii (`>= 0`) |
| `internalExamScore` | `int \| null` | Nie | Wynik egzaminu wewnętrznego (`0..74` lub `null`) |
| `internalExamAttempts` | `int` | Tak | Liczba podejść do egzaminu wewnętrznego (`>= 0`) |
| `internalExamUnlocked` | `bool` | Tak | Czy egzamin wewnętrzny został odblokowany |
| `practicalDrivesApproved` | `bool` | Tak | Czy wystawiono Przepustkę do Auta |
| `practicalHoursCompleted` | `number` | Tak | Zrealizowane godziny jazd praktycznych (`>= 0`) |
| `wordStressResistantBadge` | `bool` | Tak | Odznaka odporności na stres WORD |
| `enrolledAt` | `timestamp` | Tak | Data zapisu na kurs |
| `updatedAt` | `timestamp` | Tak | Data ostatniej aktualizacji |

---

### 2.4 `schools/{schoolId}/students/{studentId}/progress/snapshot`
Jednolity dokument migawki CRDT postępów nauki kursanta (synchronizowany przez `FirebaseOskCloudBackendAdapter` w `OskCloudSyncService`).

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `studentId` | `string` | Tak | Identyfikator kursanta (`== studentId`) |
| `userId` | `string` | Tak | UID użytkownika synchronizującego |
| `deviceId` | `string` | Tak | Identyfikator urządzenia |
| `schemaVersion` | `int` | Tak | Wersja schematu migawki (`>= 1`) |
| `updatedAtMs` | `int` | Tak | Znacznik czasu CRDT w ms (`>= 0`) |
| `updatedAt` | `timestamp` | Tak | Czas ostatniej synchronizacji |
| `answeredCount` | `int` | Tak | Liczba przerobionych pytań (`>= 0`) |
| `correctCount` | `int` | Tak | Liczba poprawnych odpowiedzi (`>= 0`) |
| `completedModuleIds` | `list` | Tak | Lista ukończonych ID modułów |
| `moduleQuizScores` | `map` | Tak | Mapa wyników quizów modułowych |
| `studySecondsByModule` | `map` | Tak | Mapa sekund nauki per moduł |
| `flashcardsMastered` | `map` | Tak | Stan opanowania fiszek |
| `payloadChecksumSha256` | `string` | Tak | Suma kontrolna SHA-256 (64 znaki hex) |

---

### 2.5 `schools/{schoolId}/vouchers/{voucherId}`
Pula kodów aktywacyjnych OSK. **Wszelkie zapisy z poziomu klienta są zablokowane** — tworzenie, aktywacja (`redeem`) i unieważnianie (`revoke`) wykonuje wyłącznie backend (Cloud Functions / Admin SDK).

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `codeHash` | `string` | Tak | Skrót SHA-256 kodu vouchera (bez jawnego tekstu) |
| `licenseCategory` | `string` | Nie | Docelowa kategoria prawa jazdy |
| `durationDays` | `int` | Tak | Czas ważności uprawnień w dniach (`> 0`) |
| `status` | `string` | Tak | `'unused' \| 'redeemed' \| 'revoked'` |
| `redeemedByUid` | `string \| null` | Nie | UID kursanta, który zrealizował voucher |
| `redeemedAt` | `timestamp \| null` | Nie | Czas realizacji vouchera |
| `createdAt` | `timestamp` | Tak | Czas wygenerowania |
| `createdByUid` | `string` | Tak | UID twórcy / procesu |

---

### 2.6 `schools/{schoolId}/study_logs/{logId}`
Niezmienny dziennik aktywnego czasu nauki e-learningowej zgodny z **art. 23 PoRD** (heartbeat z `OskStudyTimerService`).

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `studentUid` | `string` | Tak | UID kursanta (`== request.auth.uid` przy `create`) |
| `moduleId` | `string \| int` | Tak | ID modułu (`1..50` lub niepusty string `<= 64` znaków) |
| `activeSeconds` | `int` | Tak | Aktywny czas w przedziale `1..120` sekund |
| `recordedAt` | `timestamp` | Tak | Wyłącznie czas serwera (`== request.time`) |

> **Niezmienność:** `update` i `delete` są bezwzględnie zabronione dla wszystkich ról (włącznie z właścicielem OSK).

---

### 2.7 `schools/{schoolId}/protocols/{protocolId}`
Oficjalne protokoły egzaminów wewnętrznych OSK z podpisem integralności SHA-256.

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `studentId` | `string` | Tak | UID kursanta |
| `instructorUid` | `string` | Tak | UID instruktora zatwierdzającego |
| `score` | `int` | Tak | Wynik punktowy WORD (`0..74`) |
| `passed` | `bool` | Tak | Czy wynik pozytywny (`>= 68`) |
| `sha256` | `string` | Tak | Suma kontrolna SHA-256 protokołu (64 znaki hex) |
| `createdAt` | `timestamp` | Tak | Czas serwera wystawienia (`== request.time`) |

> **Niezmienność:** po utworzeniu protokół nie podlega edycji ani usunięciu z klienta (`update/delete: false`).

---

### 2.8 `schools/{schoolId}/schedule/{slotId}`
Grafik jazd praktycznych instruktorów OSK.

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `slotId` | `string` | Tak | Identyfikator okna czasowego (`== slotId`) |
| `instructorUid` | `string` | Tak | UID instruktora prowadzącego slot |
| `studentId` | `string \| null` | Nie | UID kursanta rezerwującego slot |
| `startAt` | `timestamp` | Tak | Początek jazdy |
| `endAt` | `timestamp` | Tak | Koniec jazdy (`endAt > startAt`) |
| `status` | `string` | Tak | `'open' \| 'booked' \| 'completed' \| 'cancelled'` |
| `notes` | `string` | Nie | Uwagi instruktora |
| `updatedAt` | `timestamp` | Tak | Data ostatniej aktualizacji |

---

### 2.9 `platform_config/legal_entity`
Publiczny dokument konfiguracyjny tylko-do-odczytu (ścieżka `platform_config/{docId}`, `docId == 'legal_entity'`). Zawiera dane podmiotu prowadzącego platformę, rachunek IBAN oraz telefon BLIK dla zamówień B2B (wyłącznie przelew bankowy / BLIK na telefon, bez integracji Stripe). **Wszelkie zapisy z klienta są zablokowane.**

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `publisherName` | `string` | Tak | Pełna nazwa podmiotu / imię i nazwisko |
| `legalForm` | `string` | Tak | Forma prawna (np. działalność nierejestrowana / JDG) |
| `nip` | `string` | Tak | NIP lub adnotacja `'brak (działalność nierejestrowana)'` |
| `address` | `string` | Tak | Adres korespondencyjny |
| `iban` | `string` | Tak | Numer rachunku bankowego IBAN do przelewów B2B |
| `blikPhone` | `string` | Tak | Numer telefonu do płatności BLIK na telefon |
| `supportEmail` | `string` | Tak | Kontaktowy adres e-mail wsparcia |
| `rodoEmail` | `string` | Tak | Adres e-mail do spraw RODO |
| `vatExemptionNote` | `string` | Nie | Podstawa zwolnienia z VAT (np. art. 113 ust. 1 ustawy o VAT) |
| `updatedAt` | `timestamp` | Nie | Data ostatniej aktualizacji |

---

### 2.10 `b2b_orders/{orderId}`
Zamówienia B2B szkół jazdy OSK (pakiety voucherów i konto startowe). **Wszelkie zapisy z klienta są zablokowane** — obsługiwane wyłącznie przez Cloud Functions (`createB2bOrder`, `approveB2bOrder`) oraz Admin SDK.

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `orderId` | `string` | Tak | Identyfikator zamówienia (`== orderId`) |
| `ownerUid` | `string` | Tak | UID użytkownika składającego zamówienie |
| `schoolId` | `string \| null` | Nie | Docelowy `schoolId` po założeniu/zasileniu szkoły |
| `schoolName` | `string` | Tak | Nazwa zamawiającego OSK |
| `nip` | `string` | Tak | Numer NIP szkoły |
| `registryNumber` | `string` | Tak | Numer ewidencyjny OSK |
| `billingEmail` | `string` | Tak | Adres e-mail do proformy/rachunku |
| `planId` | `string` | Tak | `'starter_trial_10' \| 'starter' \| 'pro' \| 'enterprise'` |
| `vouchersQuantity` | `int` | Tak | Liczba zamawianych kodów (`> 0`) |
| `amountNetGrosze` | `int` | Tak | Kwota netto w groszach (`>= 0`) |
| `amountGrossGrosze` | `int` | Tak | Kwota brutto w groszach (`>= 0`) |
| `currency` | `string` | Tak | `'PLN'` |
| `paymentMethod` | `string` | Tak | `'bank_transfer' \| 'blik_phone' \| 'free_trial'` |
| `paymentReference` | `string` | Tak | Tytuł przelewu / numer zamówienia |
| `iban` | `string` | Tak | Numer konta IBAN skopiowany z `platform_config/legal_entity` |
| `blikPhone` | `string` | Tak | Numer BLIK na telefon z `platform_config/legal_entity` |
| `status` | `string` | Tak | `'pending_transfer' \| 'paid' \| 'cancelled' \| 'refunded'` |
| `rodoAcceptedAt` | `timestamp` | Tak | Czas akceptacji umowy powierzenia RODO art. 28 |
| `rodoDocumentSha256` | `string` | Tak | Skrót SHA-256 zaakceptowanej umowy RODO (64 znaki hex) |
| `paidAt` | `timestamp \| null` | Nie | Czas zaksięgowania wpłaty |
| `createdAt` | `timestamp` | Tak | Czas utworzenia zamówienia |
| `updatedAt` | `timestamp` | Tak | Czas ostatniej aktualizacji |

---

### 2.11 `users/{uid}/entitlements/{docId}`
Uprawnienia subskrypcyjne B2C / PRO użytkownika (głównie `docId == 'pro'`). **Wszelkie zapisy z klienta są zablokowane** — aktualizowane wyłącznie po stronie serwera (Cloud Functions / webhook IAP StoreKit 2 / Google Play / RevenueCat / `redeemOskVoucher`).

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `uid` | `string` | Tak | UID użytkownika (`== uid`) |
| `isPro` | `bool` | Tak | Czy użytkownik posiada aktywny dostęp PRO |
| `source` | `string` | Tak | `'storekit' \| 'google_play' \| 'revenuecat' \| 'osk_voucher' \| 'none'` |
| `productId` | `string \| null` | Nie | ID produktu IAP (`prawko_pro_monthly`, `prawko_pro_quarterly`, `prawko_pro_lifetime`) |
| `licenseCategories` | `list` | Tak | Lista odblokowanych kategorii prawa jazdy |
| `schoolId` | `string \| null` | Nie | Powiązany `schoolId`, jeśli aktywowano voucherem OSK |
| `expiresAt` | `timestamp \| null` | Nie | Data wygaśnięcia subskrypcji (`null` dla lifetime) |
| `updatedAt` | `timestamp` | Tak | Data ostatniej synchronizacji |

---

### 2.12 `pairing_tickets/{ticketId}`
Krótkotrwałe (TTL 5 minut) jednorazowe bilety parowania Telefon ↔ Laptop. **Wszelkie zapisy i listowanie z klienta są zablokowane** — obsługiwane przez Cloud Function `createPairingCustomToken`. Twórca biletu (`creatorUid == request.auth.uid`) może wykonać `get` w celu sprawdzenia statusu.

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `ticketId` | `string` | Tak | Identyfikator biletu (`== ticketId`) |
| `creatorUid` | `string` | Tak | UID urządzenia inicjującego parowanie |
| `codeHash` | `string` | Tak | Skrót SHA-256 jednorazowego kodu parowania |
| `status` | `string` | Tak | `'active' \| 'redeemed' \| 'expired'` |
| `redeemedByDeviceId` | `string \| null` | Nie | Identyfikator sparowanego urządzenia |
| `createdAt` | `timestamp` | Tak | Czas wygenerowania biletu |
| `expiresAt` | `timestamp` | Tak | Czas wygaśnięcia (`createdAt + 5 min`) |
| `redeemedAt` | `timestamp \| null` | Nie | Czas użycia biletu |

---

### 2.13 `question_reports/{reportId}`
Zgłoszenia błędów merytorycznych, językowych lub mediów w pytaniach egzaminacyjnych. Zapis (`create`) dostępny dla uwierzytelnionego użytkownika z rygorystyczną walidacją anty-spamową dozwolonych pól i limitów długości.

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `reportId` | `string` | Tak | Identyfikator zgłoszenia (`== reportId`, `1..128` znaków) |
| `uid` | `string` | Tak | UID zgłaszającego (`== request.auth.uid`) |
| `questionId` | `string \| int` | Tak | ID pytania w bazie (`1..999999` lub string `1..64` znaków) |
| `officialQuestionNumber` | `string` | Nie | Oficjalny numer pytania Ministerstwa (`0..64` znaków) |
| `issueType` | `string` | Tak | `'legal_error' \| 'typo' \| 'translation' \| 'media_broken' \| 'explanation' \| 'other'` |
| `comment` | `string` | Tak | Opis błędu (`1..1000` znaków) |
| `languageCode` | `string` | Tak | `'PL' \| 'EN' \| 'DE' \| 'UA'` |
| `appVersion` | `string` | Tak | Wersja aplikacji (`1..32` znaków) |
| `status` | `string` | Tak | Przy `create` wyłącznie `'open'` |
| `createdAt` | `timestamp` | Tak | Wyłącznie czas serwera (`== request.time`) |

---

### 2.14 `schools/{schoolId}/settings/security`
Dokument bezpieczeństwa szkoły (ścieżka `settings/{docId}`, `docId == 'security'`). Przechowuje wyłącznie posolony skrót SHA-256 PIN-u stanowiska Kiosk / odblokowania oraz licznik prób brute-force. **Wszelkie zapisy z klienta są zablokowane** — obsługiwane wyłącznie przez Cloud Functions (`registerOskSchoolOwner`, `verifySchoolPin`). Odczyt `get` wyłącznie dla `owner`.

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `kioskPinSha256` | `string` | Tak | Skrót SHA-256 posolonego PIN-u Kiosku (64 znaki hex) |
| `pinSalt` | `string` | Tak | Losowa sól kryptograficzna (16 bajtów) |
| `pinConfigured` | `bool` | Tak | Czy właściciel ustawił własny PIN |
| `failedAttempts` | `int` | Tak | Licznik kolejnych błędnych prób (`>= 0`) |
| `lastFailedAt` | `timestamp \| null` | Nie | Czas ostatniej nieudanej próby |
| `lockedUntil` | `timestamp \| null` | Nie | Czas blokady czasowej po 5 błędnych próbach |
| `updatedByUid` | `string` | Tak | UID administratora aktualizującego PIN |
| `updatedAt` | `timestamp` | Tak | Czas ostatniej modyfikacji |

---

### 2.15 `schools/{schoolId}/public/branding`
Publiczny dokument co-brandingu / White-Label szkoły OSK (ścieżka `public/{docId}`, `docId == 'branding'`). Odczyt `get` jest publiczny (wymagany przy podglądzie szkoły podczas realizacji vouchera oraz dla kursantów), natomiast `list` jest zablokowane. Zapis wyłącznie dla `owner` szkoły (lub Admin SDK przy zakładaniu szkoły).

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `schoolId` | `string` | Tak | Identyfikator szkoły (`== schoolId`) |
| `schoolCode` | `string` | Tak | Krótki kod szkoły OSK (`1..64` znaków) |
| `schoolName` | `string` | Tak | Pełna nazwa wyświetlana OSK |
| `city` | `string` | Tak | Miasto siedziby OSK |
| `phone` | `string` | Tak | Telefon kontaktowy dla kursantów |
| `email` | `string` | Nie | Adres e-mail kontaktowy OSK |
| `websiteUrl` | `string` | Nie | Adres strony WWW OSK |
| `logoUrl` | `string` | Nie | Publiczny URL logo w Firebase Storage (`schools/{schoolId}/branding/*`) |
| `accentColorHex` | `int` | Tak | Kolor akcentu brandingu (ARGB int) |
| `googleMapsReviewUrl` | `string` | Nie | Link do wizytówki i opinii Google Maps |
| `referralBonusText` | `string` | Nie | Opis bonusu poleceń dla kursantów |
| `updatedAt` | `timestamp` | Tak | Data ostatniej aktualizacji |

---

### 2.16 `schools/{schoolId}/instructors/{instructorId}`
Rejestr instruktorów oraz przypisanych pojazdów szkoleniowych OSK. Zastępuje statyczne listy demo i fikcyjne numery rejestracyjne.

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `instructorId` | `string` | Tak | Identyfikator dokumentu (`== instructorId`) |
| `uid` | `string \| null` | Nie | UID konta instruktora w Firebase Auth |
| `displayName` | `string` | Tak | Imię i nazwisko instruktora (`1..120` znaków) |
| `phone` | `string` | Tak | Numer telefonu (`0..32` znaków) |
| `email` | `string` | Nie | Adres e-mail instruktora |
| `carModel` | `string` | Tak | Model pojazdu szkoleniowego (`1..120` znaków) |
| `plateNumber` | `string` | Tak | Numer rejestracyjny pojazdu (`1..24` znaków) |
| `categories` | `list` | Tak | Lista kategorii uprawnień instruktora (np. `['B', 'A']`) |
| `active` | `bool` | Tak | Czy instruktor jest aktywny w grafiku |
| `createdAt` | `timestamp` | Tak | Czas utworzenia rekordu (niezmienny) |
| `updatedAt` | `timestamp` | Tak | Czas ostatniej aktualizacji |

---

### 2.17 `schools/{schoolId}/groups/{groupId}`
Grupy kursowe i harmonogram 15×2h wykładów dla sprawozdawczości OSK / Starostwa.

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `groupId` | `string` | Tak | Identyfikator grupy (`== groupId`) |
| `name` | `string` | Tak | Nazwa grupy (np. generowana z bieżącej daty) |
| `licenseCategory` | `string` | Tak | `'A' \| 'A1' \| 'A2' \| 'AM' \| 'B' \| 'B+E' \| 'C' \| 'C+E' \| 'D' \| 'T'` |
| `instructorUid` | `string` | Tak | UID wykładowcy / opiekuna grupy |
| `instructorName` | `string` | Tak | Imię i nazwisko wykładowcy |
| `startDate` | `timestamp` | Tak | Data rozpoczęcia kursu |
| `endDate` | `timestamp` | Tak | Data zakończenia kursu (`>= startDate`) |
| `sessions` | `list` | Tak | Lista bloków wykładowych (max 30 elementów) |
| `studentIds` | `list` | Tak | Lista UID przypisanych kursantów (max 500 elementów) |
| `active` | `bool` | Tak | Czy grupa jest aktywna |
| `createdAt` | `timestamp` | Tak | Czas utworzenia grupy (niezmienny) |
| `updatedAt` | `timestamp` | Tak | Czas ostatniej aktualizacji |

---

### 2.18 `schools/{schoolId}/announcements/{announcementId}` (+ `acks/{uid}`)
Tablica komunikatów szkoły OSK dla kursantów oraz podkolekcja potwierdzeń przeczytania `acks/{uid}`.

#### Dokument ogłoszenia (`announcements/{announcementId}`)

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `announcementId` | `string` | Tak | Identyfikator ogłoszenia (`== announcementId`) |
| `title` | `string` | Tak | Tytuł komunikatu (`1..160` znaków) |
| `body` | `string` | Tak | Treść komunikatu (`1..4000` znaków) |
| `type` | `string` | Tak | `'info' \| 'urgent' \| 'schedule' \| 'exam'` |
| `targetGroupId` | `string \| null` | Nie | ID grupy docelowej lub `null` dla całej szkoły |
| `authorUid` | `string` | Tak | UID autora (właściciela/instruktora) |
| `authorName` | `string` | Tak | Nazwa autora |
| `pinned` | `bool` | Nie | Czy ogłoszenie jest przypięte na górze |
| `createdAt` | `timestamp` | Tak | Data publikacji (niezmienna) |
| `updatedAt` | `timestamp` | Tak | Data ostatniej aktualizacji |

#### Potwierdzenie odczytu (`announcements/{announcementId}/acks/{uid}`)

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `uid` | `string` | Tak | UID kursanta/członka (`== uid`, `== request.auth.uid`) |
| `announcementId` | `string` | Tak | Identyfikator ogłoszenia (`== announcementId`) |
| `readAt` | `timestamp` | Tak | Wyłącznie czas serwera (`== request.time`) |

---

### 2.19 `schools/{schoolId}/students/{studentId}/assignments/{assignmentId}`
Zdalne zadania domowe przypisywane kursantowi przez instruktora w czasie rzeczywistym.

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `assignmentId` | `string` | Tak | Identyfikator zadania (`== assignmentId`) |
| `studentId` | `string` | Tak | UID kursanta (`== studentId`) |
| `assignedByUid` | `string` | Tak | UID instruktora/właściciela zlecającego zadanie |
| `assignedByName` | `string` | Tak | Imię i nazwisko zlecającego |
| `title` | `string` | Tak | Tytuł zadania (`1..160` znaków) |
| `description` | `string` | Nie | Instrukcja dla kursanta (`0..1000` znaków) |
| `type` | `string` | Tak | `'module' \| 'thematic_category' \| 'exam_traps' \| 'word_simulation' \| 'custom'` |
| `targetId` | `string` | Tak | Docelowy identyfikator działu/modułu/zestawu |
| `dueAt` | `timestamp` | Tak | Termin wykonania zadania |
| `status` | `string` | Tak | `'pending' \| 'in_progress' \| 'completed' \| 'overdue'` |
| `scorePercent` | `int \| null` | Nie | Wynik wykonania (`0..100` lub `null`) |
| `completedAt` | `timestamp \| null` | Nie | Czas ukończenia zadania |
| `createdAt` | `timestamp` | Tak | Czas zlecenia zadania (niezmienny) |
| `updatedAt` | `timestamp` | Tak | Czas ostatniej aktualizacji |

---

### 2.20 `schools/{schoolId}/students/{studentId}/practical/{docId}` (oraz `driving_lessons/{lessonId}`)
Oceny 20 obowiązkowych zadań egzaminacyjnych WORD (`docId == 'skills_checklist'`) oraz dziennik indywidualnych lekcji praktycznych (`driving_lessons/{lessonId}`). Kursant może wyłącznie odczytywać własne wpisy — zapis należy wyłącznie do `owner` lub przypisanego `instructor`.

#### Karta 20 zadań WORD (`practical/skills_checklist`)

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `studentId` | `string` | Tak | UID kursanta (`== studentId`) |
| `ratings` | `map` | Tak | Mapa `taskId -> int (0..3)` (`0` = nieoceniono) |
| `notesByTask` | `map` | Nie | Mapa notatek instruktora per zadanie |
| `totalHoursCompleted` | `number` | Tak | Suma wyjeżdżonych godzin (`0..1000`) |
| `readinessPercent` | `int` | Tak | Wyliczona gotowość praktyczna (`0..100`) |
| `lastInstructorUid` | `string` | Tak | UID ostatnio oceniającego instruktora |
| `updatedAt` | `timestamp` | Tak | Czas ostatniej aktualizacji |

#### Wpis jazdy praktycznej (`students/{studentId}/driving_lessons/{lessonId}`)

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `lessonId` | `string` | Tak | Identyfikator lekcji (`== lessonId`) |
| `studentId` | `string` | Tak | UID kursanta (`== studentId`) |
| `instructorUid` | `string` | Tak | UID instruktora prowadzącego jazdę |
| `instructorName` | `string` | Tak | Imię i nazwisko instruktora |
| `startedAt` | `timestamp` | Tak | Data i godzina rozpoczęcia jazdy |
| `durationMinutes` | `int` | Tak | Czas trwania jazdy w minutach (`1..480`) |
| `topicSummary` | `string` | Tak | Zrealizowany zakres szkolenia (`1..500` znaków) |
| `notes` | `string` | Nie | Uwagi instruktora (`0..2000` znaków) |
| `instructorSigned` | `bool` | Tak | Potwierdzenie podpisem instruktora |
| `createdAt` | `timestamp` | Tak | Czas utworzenia wpisu (niezmienny) |

---

### 2.21 `schools/{schoolId}/lecturer_notes/{questionId}`
Wskazówki i komentarze wykładowców OSK przypisane do konkretnych pytań z bazy Ministerstwa. Widoczne na urządzeniach wszystkich aktywnych kursantów danej szkoły.

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `questionId` | `string` | Tak | ID pytania (`== questionId`) |
| `officialQuestionNumber` | `string` | Nie | Oficjalny numer pytania WORD |
| `noteText` | `string` | Tak | Treść wskazówki wykładowcy (`1..2000` znaków) |
| `authorUid` | `string` | Tak | UID autora (`owner` lub `instructor`) |
| `authorName` | `string` | Tak | Imię i nazwisko wykładowcy |
| `createdAt` | `timestamp` | Tak | Czas utworzenia (niezmienny) |
| `updatedAt` | `timestamp` | Tak | Czas ostatniej aktualizacji (`== request.time`) |

---

### 2.22 `schools/{schoolId}/analytics/summary`
Zagregowane statystyki zdawalności i słabych działów szkoły (ścieżka `analytics/{docId}`, `docId == 'summary'`). **Wszelkie zapisy z klienta są zablokowane** — dokument przelicza wyłącznie trigger Cloud Function `aggregateSchoolAnalytics` na podstawie `progress/snapshot` oraz `protocols`.

| Pole | Typ | Wymagane | Opis / Ograniczenia |
| :--- | :--- | :---: | :--- |
| `schoolId` | `string` | Tak | Identyfikator szkoły (`== schoolId`) |
| `totalStudents` | `int` | Tak | Liczba kursantów objętych statystyką (`>= 0`) |
| `activeStudents` | `int` | Tak | Liczba aktywnych kursantów (`>= 0`) |
| `totalProtocolsCount` | `int` | Tak | Liczba ukończonych egzaminów wewnętrznych (`>= 0`) |
| `passedProtocolsCount` | `int` | Tak | Liczba zdanych egzaminów wewnętrznych (`>= 0`) |
| `schoolPassRatePercent` | `number` | Tak | Procent zdawalności szkoły (`0..100`) |
| `averageExamScore` | `number` | Tak | Średni wynik punktowy WORD (`0..74`) |
| `weaknessByModule` | `map` | Tak | Mapa błędów per dział tematyczny (`1..22`) |
| `hardestQuestions` | `list` | Tak | Top 10 najtrudniejszych pytań w szkole |
| `updatedAt` | `timestamp` | Tak | Czas ostatniej agregacji serwerowej |

---

## 3. Macierz uprawnień RBAC

| Kolekcja / Dokument | `owner` | `instructor` | `student` | Niezalogowany / Inny użytkownik | Admin SDK / Functions |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `platform_config/legal_entity` | `get` | `get` | `get` | `get` (tylko-do-odczytu) | Pełny dostęp |
| `b2b_orders/{orderId}` | `read` własnych zamówień | **Brak dostępu** | **Brak dostępu** | `read` własnych zamówień (po `ownerUid`) | Pełny dostęp |
| `users/{uid}/entitlements/{docId}` | `read` własnych | `read` własnych | `read` własnych | `read` własnych (`auth.uid == uid`) | Pełny dostęp |
| `pairing_tickets/{ticketId}` | `get` własnych (`creatorUid`) | `get` własnych (`creatorUid`) | `get` własnych (`creatorUid`) | `get` własnych (`creatorUid`), brak `list` | Pełny dostęp |
| `question_reports/{reportId}` | `create`, `read` własnych | `create`, `read` własnych | `create`, `read` własnych | `create`, `read` własnych (po zalogowaniu) | Pełny dostęp |
| `schools/{schoolId}` | `read, write` | **Brak dostępu** | **Brak dostępu** | **Brak dostępu** | Pełny dostęp |
| `members/{uid}` (oraz `collectionGroup`) | `read, write` (bez zmiany własnej roli/active i bez samousunięcia) | `get` własnego `uid` + `collectionGroup` własnego `uid` | `get` własnego `uid` + `collectionGroup` własnego `uid` | **Brak dostępu** | Pełny dostęp |
| `settings/security` | `get` | **Brak dostępu** | **Brak dostępu** | **Brak dostępu** | Pełny dostęp |
| `public/branding` | `get, create, update` | `get` | `get` | `get` (brak `list`) | Pełny dostęp |
| `instructors/{instructorId}` | `read, write` | `read` | `read` | **Brak dostępu** | Pełny dostęp |
| `groups/{groupId}` | `read, write` | `read`, `create/update` własnych grup | `read` grup z `uid in studentIds` | **Brak dostępu** | Pełny dostęp |
| `announcements/{announcementId}` | `read, write` | `read`, `create/update/delete` własnych | `read` | **Brak dostępu** | Pełny dostęp |
| `announcements/.../acks/{uid}` | `read`, `create/update` własnego `uid` | `read`, `create/update` własnego `uid` | `read, create, update` własnego `uid` | **Brak dostępu** | Pełny dostęp |
| `students/{studentId}` | `read, write` | `read, update` (tylko `assignedInstructorId == uid`) | `read` własnego dokumentu | **Brak dostępu** | Pełny dostęp |
| `students/{studentId}/progress/snapshot` | `read, create, update` | `read, create, update` (przypisani kursanci) | `read, create, update` własnego `studentId` | **Brak dostępu** | Pełny dostęp |
| `students/{studentId}/assignments/{id}` | `read, write` | `read, create, update, delete` (przypisani) | `read`, `update` statusu/wyniku własnego zadania | **Brak dostępu** | Pełny dostęp |
| `students/{studentId}/practical/{docId}` | `read, create, update, delete` | `read, create, update` (przypisani kursanci) | `read` własnego dokumentu | **Brak dostępu** | Pełny dostęp |
| `students/{studentId}/driving_lessons/{id}` | `read, create, update, delete` | `read, create, update` (przypisani kursanci) | `read` własnych lekcji | **Brak dostępu** | Pełny dostęp |
| `vouchers/{voucherId}` | `read` | **Brak dostępu** | **Brak dostępu** | **Brak dostępu** | Pełny dostęp |
| `study_logs/{logId}` | `read` | `read` (przypisani kursanci) | `read` własnych, `create` (`1..120s`, `request.time`) | **Brak dostępu** | Pełny dostęp |
| `protocols/{protocolId}` | `read, create` | `read, create` (przypisani kursanci) | `read` własnych protokołów | **Brak dostępu** | Pełny dostęp |
| `schedule/{slotId}` | `read, write` | `read, write` własnych slotów (`instructorUid == uid`) | `read` (`open` lub własne `studentId`) | **Brak dostępu** | Pełny dostęp |
| `lecturer_notes/{questionId}` | `read, write` | `read, write` | `read` | **Brak dostępu** | Pełny dostęp |
| `analytics/summary` | `read` | `read` | **Brak dostępu** | **Brak dostępu** | Pełny dostęp |

---

## 4. Indeksy złożone (`firestore.indexes.json`) oraz Firebase Storage (`storage.rules`)

1. **`firestore.indexes.json`:**
   - `fieldOverrides` z zakresem `COLLECTION_GROUP`:
     - `vouchers.codeHash` (`ASCENDING`) — wyszukiwanie kodu w `collectionGroup('vouchers')` podczas realizacji w `redeemOskVoucher`.
     - `members.uid` (`ASCENDING`) — wykrywanie przypisanych szkół w `collectionGroup('members')` po zalogowaniu w `FirebaseAuth`.
   - Indeksy złożone (`indexes`):
     - `vouchers` (`COLLECTION_GROUP`): `codeHash` (`ASCENDING`) + `status` (`ASCENDING`).
     - `schedule` (`COLLECTION`): `instructorUid` (`ASCENDING`) + `startAt` (`ASCENDING`), `status` (`ASCENDING`) + `startAt` (`ASCENDING`), `studentId` (`ASCENDING`) + `startAt` (`ASCENDING`).
     - `announcements` (`COLLECTION`): `targetGroupId` (`ASCENDING`) + `createdAt` (`DESCENDING`), `type` (`ASCENDING`) + `createdAt` (`DESCENDING`), `pinned` (`DESCENDING`) + `createdAt` (`DESCENDING`).
     - `study_logs` (`COLLECTION`): `studentUid` (`ASCENDING`) + `recordedAt` (`DESCENDING`).
     - `protocols` (`COLLECTION`): `studentId` (`ASCENDING`) + `createdAt` (`DESCENDING`).
     - `assignments` (`COLLECTION`): `status` (`ASCENDING`) + `dueAt` (`ASCENDING`).
     - `b2b_orders` (`COLLECTION`): `ownerUid` (`ASCENDING`) + `createdAt` (`DESCENDING`).
2. **`storage.rules`:**
   - `schools/{schoolId}/branding/{fileName}`:
     - `read`: publiczny odczyt logo OSK (`allow read: if true;`).
     - `write` (`create`, `update`): wyłącznie aktywny właściciel szkoły (`owner` w Firestore `schools/{schoolId}/members/$(request.auth.uid)`), rozmiar pliku `<= 2 MB` (`2 * 1024 * 1024` bajtów), `contentType.matches('image/.*')`.
     - `delete`: wyłącznie aktywny `owner` szkoły.
   - Domyślna blokada dla wszystkich pozostałych ścieżek Storage.
