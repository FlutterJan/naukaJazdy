# Cloud Firestore Schema & Multi-Tenant RBAC (`nauka_jazdy` B2B OSK)

Dokument definiuje produkcyjną strukturę kolekcji Cloud Firestore dla modułu B2B OSK, synchronizacji postępów kursantów (`OskCloudSyncService`), panelu administracyjnego (`OskAdminStateService`) oraz niezmiennego rejestru czasu nauki wymaganego przez **art. 23 ustawy Prawo o ruchu drogowym (PoRD)**.

---

## 1. Zasady ogólne i izolacja najemców (`schoolId`)

1. **Ścisła izolacja międzyszkolna (`Multi-Tenancy`):** wszystkie dane operacyjne OSK są zagnieżdżone pod `schools/{schoolId}`. Żaden użytkownik nie ma dostępu (odczytu ani zapisu) do dokumentów szkoły, w której nie posiada aktywnego dokumentu członkostwa `schools/{schoolId}/members/{uid}` z polem `active == true`.
2. **Domyślna blokada (`Default Deny`):** każda ścieżka nieujęta jawnie w `firestore.rules` jest zablokowana (`allow read, write: if false`).
3. **Brak zaufania do klienta w operacjach krytycznych:**
   - Tworzenie, realizacja i unieważnianie voucherów (`vouchers`) odbywa się wyłącznie po stronie serwera (Cloud Functions / Firebase Admin SDK).
   - Użytkownik nie może samodzielnie zmienić swojej roli ani flagi `active` w `members/{uid}`.
   - Dziennik czasu nauki (`study_logs`) jest niezmienny (append-only) i wymaga serwerowego znacznika czasu `request.time`.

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

## 3. Macierz uprawnień RBAC

| Kolekcja | `owner` | `instructor` | `student` | Admin SDK / Functions |
| :--- | :---: | :---: | :---: | :---: |
| `schools/{schoolId}` | `read, write` | **Brak dostępu** | **Brak dostępu** | Pełny dostęp |
| `members/{uid}` | `read, write` (bez zmiany własnej roli/active i bez samousunięcia) | `get` własnego `uid` | `get` własnego `uid` | Pełny dostęp |
| `students/{studentId}` | `read, write` | `read, update` (tylko `assignedInstructorId == uid`) | `read` własnego dokumentu | Pełny dostęp |
| `students/{studentId}/progress/snapshot` | `read, create, update` | `read, create, update` (przypisani kursanci) | `read, create, update` własnego `studentId` | Pełny dostęp |
| `vouchers/{voucherId}` | `read` | **Brak dostępu** | **Brak dostępu** | Pełny dostęp |
| `study_logs/{logId}` | `read` | `read` (przypisani kursanci) | `read` własnych, `create` (`1..120s`, `request.time`) | Pełny dostęp |
| `protocols/{protocolId}` | `read, create` | `read, create` (przypisani kursanci) | `read` własnych protokołów | Pełny dostęp |
| `schedule/{slotId}` | `read, write` | `read, write` własnych slotów (`instructorUid == uid`) | `read` (`open` lub własne `studentId`) | Pełny dostęp |
