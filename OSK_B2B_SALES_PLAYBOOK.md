# 📘 OSK_B2B_SALES_PLAYBOOK.md — Podręcznik Operacyjno-Sprzedażowy B2B dla Właściciela Systemu

> **Cel dokumentu:** Kompletny zestaw narzędzi do natychmiastowego pozyskiwania i wdrażania Ośrodków Szkolenia Kierowców (OSK) w Polsce — od pierwszego kontaktu (telefon / wizyta w biurze / cold-email), przez zamknięcie sprzedaży z wydrukowaną ofertą A4 i 10 kodami QR, po rozliczenie księgowe i konfigurację panelu szkoły.

---

## 1. Strategia Cenowa i Pakiety B2B dla OSK

### 1.1. Tabela Cennika Hurtowego Kodów vs Abonament Nielimitowany

| Model rozliczenia | Pakiet / Próg | Cena jednostkowa / miesięczna | Co zawiera | Dla kogo najlepszy |
| :--- | :--- | :--- | :--- | :--- |
| **Pakiet Startowy (Testowy)** | **10 kodów PRO (90 dni)** | **0 zł (Gratis)** | 10 pełnych dostępów 90-dniowych dla kursantów (`B/A/C/D/T`), Co-Branding nazwy OSK, pełna baza 3549 pytań WORD 2026 + 359 znaków SVG + AI Instruktor | Każde nowe OSK na start (do położenia na biurku lub wysłania mailem) |
| **Kody Hurtowe — Pakiet Mały** | **20–49 kodów PRO (90 dni)** | **9,90 zł / kod** *(np. 20 szt. = 198 zł)* | Kody ważne 90 dni od aktywacji przez kursanta (nie wygasają w szufladzie!), eksport kart A4 do druku i CSV, 4 języki (`PL/EN/DE/UA`) | Małe OSK (1–2 instruktorów), rozliczane per kursant |
| **Kody Hurtowe — Pakiet Duży** | **50+ kodów PRO (90 dni)** | **7,90 zł / kod** *(np. 50 szt. = 395 zł)* | Wszystko jak wyżej + niższa cena jednostkowa o 20% + priorytetowy generator masowy do 100 kodów naraz | Średnie OSK, które chcą wliczać koszt dostępu w cenę kursu zamiast płacić abonament |
| **Abonament Nielimitowany — Standard** | **Szkoła do 3 instruktorów** | **149,00 zł / mies.** | **Nielimitowana** liczba kodów PRO dla kursantów, Panel Administracyjny `/osk-admin`, Tablica Wykładowcy 16:9, Kiosk `/osk/kiosk`, Protokoły A4 i Teczka Starostwa | Rozwijające się OSK (10–35 kursantów miesięcznie) — najczęstszy wybór |
| **Abonament Nielimitowany — SuperOSK** | **Bez limitu instruktorów i oddziałów** | **249,00 zł / mies.** | Wszystko z planu Standard + **nielimitowana** liczba instruktorów, wielooddziałowość (`OskCloudMultiTenantRepository`), grafik jazd, masowe grupy kursowe i pełny Co-Branding | Duże OSK i SuperOSK (4+ instruktorów, wiele oddziałów, kategorie A/B/C/D/T) |

### 1.2. Porównanie Oszczędności (Argument ROI dla Właściciela OSK)
* **Tradycyjne pakiety konkurencji (ZdamyTo / Grupa Image / Vademecum):** koszt ok. **18–35 zł za jednego kursanta** (często z dopłatami za e-wykłady, obcokrajowców `UA/EN/DE` lub brak aplikacji mobilnej offline).
* **Przykład dla szkoły szkolącej 25 kursantów miesięcznie:**
  * Konkurencja (np. 25 × 22 zł): **550 zł / mies.** (`6 600 zł / rok`).
  * Nasz Abonament Standard (`149 zł / mies.`): **oszczędność 401 zł miesięcznie (`4 812 zł rocznie`)**, przy czym szkoła dostaje dodatkowo: E-Wykłady 30h z Anti-Skip Timerem (art. 23 ustawy), Protokoły Egzaminu Wewnętrznego A4 z SHA-256 i Kiosk Biurowy.
* **Jak OSK na tym zarabia dodatkowo:** Szkoła może wliczyć dostęp w cenę kursu (podnosząc marżę) albo sprzedawać kod kursantowi w biurze za **25–30 zł** (kupując hurtowo za **7,90–9,90 zł** lub mając go w abonamencie **0 zł** krańcowego kosztu).

### 1.3. Rozliczanie na Start: Działalność Nierejestrowana vs Przejście na JDG

#### A. Start bez zakładania firmy — Działalność Nierejestrowana (art. 5 ustawy Prawo przedsiębiorców)
Na etapie pierwszych 5–20 szkół OSK nie musisz zakładać JDG ani płacić składek ZUS, jeśli spełniasz warunki:
1. **Warunek przychodu:** Twój przychód należny z działalności nie przekracza ustawowego limitu dla działalności nierejestrowanej (w 2026 r. próg kwartalny / miesięczny powiązany z płacą minimalną — pilnuj bieżącego limitu w przepisach na dany miesiąc/kwartał i nie prowadziłeś firmy w ostatnich 60 miesiącach).
2. **Zwolnienie z VAT (art. 113 ust. 1 ustawy o VAT):** Korzystasz ze zwolnienia podmiotowego z VAT (do 200 000 zł obrotu rocznie) — sprzedajesz usługi bez doliczania 23% VAT.
3. **Dokument księgowy dla OSK (Rachunek / Faktura bez VAT):**
   * Właściciel OSK **może bez problemu wrzucić Twój rachunek w koszty uzyskania przychodu (KUP)** swojej szkoły jazdy!
   * Na żądanie OSK (lub standardowo przy każdej sprzedaży B2B) wystawiasz **Rachunek** (lub fakturę bez VAT zgodnie z art. 106b ust. 2 i 3 Ordynacji podatkowej / ustawy o VAT) zawierający:
     * numer kolejny i datę wystawienia,
     * Twoje imię, nazwisko i adres zamieszkania (bez NIP — w polu NIP sprzedawcy wpisujesz „brak / działalność nierejestrowana”),
     * pełną nazwę, adres i **NIP nabywcy (OSK)**,
     * nazwę usługi: *„Udzielenie licencji na oprogramowanie edukacyjne B2B – pakiet [X] kodów dostępu / abonament miesięczny OSK”*,
     * kwotę do zapłaty (np. `149,00 zł`), adnotację: *„Sprzedawca zwolniony podmiotowo z podatku VAT na podstawie art. 113 ust. 1 ustawy o VAT. Działalność nierejestrowana (art. 5 ustawy Prawo przedsiębiorców).”*,
     * formę i termin płatności (przelew na konto / BLIK na telefon).
4. **Podatek dochodowy:** Przychody z działalności nierejestrowanej wykazujesz raz w roku w zeznaniu rocznym **PIT-36** (rubryka „Działalność nierejestrowana”) i płacisz podatek według skali (12% po uwzględnieniu kwoty wolnej 30 000 zł i kosztów, np. domeny/hostingu).
5. **Uwaga na umowy B2B i RODO:** W generatorze `/osk-b2b/checkout` dostępna jest gotowa Proforma / Rachunek B2B oraz Umowa Powierzenia Przetwarzania Danych Osobowych (RODO art. 28) — podpisujesz ją jako osoba fizyczna prowadząca działalność nierejestrowaną (podając imię, nazwisko, adres i e-mail).

#### B. Kiedy i jak przejść na JDG (Jednoosobową Działalność Gospodarczą)
* **Moment przejścia:** Gdy miesięczna sprzedaż zbliża się do ustawowego limitu działalności nierejestrowanej (np. **20+ aktywnych szkół w abonamencie 149 zł = ~3 000 zł/mies.**) lub gdy duże OSK wymaga faktury z pełnym NIP sprzedawcy.
* **Kroki przy rejestracji w CEIDG (online przez Profil Zaufany / mObywatel):**
  1. Kody PKD: główny **`62.01.Z`** (Działalność związana z oprogramowaniem) lub **`58.29.Z`** (Działalność wydawnicza w zakresie pozostałego oprogramowania), dodatkowo `63.11.Z`, `85.59.B`.
  2. ZUS na start: **Ulga na Start** (pierwsze 6 pełnych miesięcy: tylko składka zdrowotna, 0 zł składek społecznych), a następnie **Preferencyjny ZUS** przez 24 miesiące.
  3. Forma opodatkowania: przy niskich kosztach własnych (SaaS/aplikacja) bardzo korzystny jest **Ryczałt od przychodów ewidencjonowanych 12%** (usługi związane z oprogramowaniem `62.01.Z`) lub **8,5%** (licencje / usługi edukacyjne — warto skonsultować klasyfikację PKWiU z księgowym).
  4. VAT: dopóki nie przekroczysz 200 000 zł rocznie, nadal możesz korzystać ze zwolnienia z VAT (art. 113), chyba że szkoły będą chciały odliczać VAT — wtedy dobrowolnie rejestrujesz się jako czynny podatnik VAT (VAT-R) i przechodzisz na faktury 23% VAT.

---

## 2. Skrypt Rozmowy Telefonicznej i Spotkania na Żywo w Biurze OSK (3 Minuty)

### 2.1. Pierwsze 20 Sekund (Telefon lub Wejście do Biura OSK)

> **Zasada żelazna:** Nie mów *„Dzień dobry, chciałbym zaprezentować nowoczesną aplikację do nauki jazdy...”* (to brzmi jak telemarketer i kończy się w 5 sekund). Mów językiem **oszczędności pieniędzy, czasu instruktorów i kontroli ze Starostwa**.

**Wersja na telefon (20 sekund):**
> *„Dzień dobry, panie [Imię]! Nazywam się [Twoje Imię], wspieram lokalne szkoły jazdy w [Miasto/Region]. Dzwonię na 30 sekund, bo sprawdziłem, ile średnio płacą tu szkoły za kody do testów WORD — przy 20–30 kursantach wychodzi 500–600 zł miesięcznie. Zrobiliśmy polski system dla OSK, który ma oficjalne testy 2026, e-wykłady 30h i automatyczne protokoły do Starostwa za stałe 149 zł miesięcznie bez limitu kursantów. Przygotowałem dla [Nazwa Szkoły] 10 darmowych kodów PRO z Waszym logo do przetestowania z kursantami — czy mogę podrzucić Panu/Pani jutro wydrukowany pakiet na 3 minuty, albo wysłać mailem?”*

**Wersja na wejście do biura OSK (20 sekund):**
*(Kładziesz na biurku wydrukowany arkusz A4 z jego nazwą szkoły i 10 kodami QR)*
> *„Dzień dobry! Mam na imię [Twoje Imię]. Zrobiłem coś konkretnie dla [Nazwa Szkoły] — to jest 10 pełnych, 90-dniowych kodów na testy WORD 2026 z logo Waszej szkoły, które może Pan od razu rozdać dzisiejszym kursantom za darmo. Pokażę Panu w 2 minuty na ekranie jedną rzecz: jak ten system sam pilnuje 30 godzin e-wykładów i drukuje gotowy protokół egzaminu wewnętrznego A4 dla Starostwa, a kosztuje ułamek tego, co płacicie teraz za kody.”*

### 2.2. Przygotowanie Przed Spotkaniem: Generator Oferty z 10 Kodami QR (`OskSalesProposalGeneratorScreen`)

Przed wyjściem z domu lub w samochodzie przed wejściem do OSK wykonaj 4 kroki:
1. Otwórz aplikację na laptopie i wejdź bezpośrednio pod adres: **`/osk-b2b/proposal`** (`OskSalesProposalGeneratorScreen`).
2. Wpisz dane szkoły (znalezione w Google Maps / CEIDG):
   * **Nazwa OSK** (np. `OSK Expert Jan Kowalski`),
   * **Imię i nazwisko właściciela**, **miasto**, **telefon** i **e-mail kontaktowy** szkoły,
   * **Szacowana liczba kursantów miesięcznie** (suwak, np. `25`), żeby automatycznie policzyło roczną oszczędność na Stronie 1.
3. Kliknij generowanie spersonalizowanej oferty A4 (`OskSalesProposalBundle`):
   * **Strona 1:** List przewodni ze spersonalizowaną kalkulacją oszczędności oraz wizualizacją Co-Brandingu szkoły.
   * **Strona 2:** Gotowy arkusz **10 działających kodów QR PRO** (8 + 2 karty startowe z liniami cięcia `✂` i instrukcją aktywacji w 3 krokach).
4. **Wydrukuj w kolorze na dobrym papierze** (lub wyeksportuj do PDF, jeśli wysyłasz przed rozmową) i **połóż na biurku właściciela na samym początku spotkania**. Fizyczna kartka z nazwą *jego* szkoły i gotowymi kodami QR sprawia, że właściciel nie wyrzuca oferty i od razu widzi gotowy produkt.

### 2.3. Przebieg 3-Minutowego Spotkania na Biurku (Krok po Kroku)

* **0:00 – 0:30 (Haczyk + Kartka na biurko):** Wręczasz wydruk z `/osk-b2b/proposal` i mówisz kwestię otwierającą.
* **0:30 – 1:30 (Demo „Przepustki do Auta” i Protokołu A4):** Otwierasz laptopa na `/osk-admin` (Live Demo, PIN **`2026`**) i pokazujesz 3 ekrany:
  1. **Karta Kursanta (`OskAdminStudentDetailDrawer`):** widać od razu, czy kursant zdał 15 modułów e-wykładów i egzamin wewnętrzny (`68/74 pkt`), czy ma już **„Przepustkę do Auta”** przed jazdą w mieście.
  2. **Protokół A4 dla Starostwa (`/osk/protocol`):** 1 kliknięcie i masz gotowy do druku oficjalny protokół z listą 32 pytań, czasem nauki i sumą kontrolną SHA-256.
  3. **Tablica Wykładowcy 16:9 (rzutnik):** oficjalne polskie znaki drogowe SVG 1:1 wg Czerwonej Księgi + wskaźnik laserowy + symulator skrzyżowań 2D z łamanym pierwszeństwem.
* **1:30 – 2:30 (Obliczenie Oszczędności):** Otwierasz kalkulator na `/dla-szkol-jazdy` (lub wskazujesz wyliczenie na Stronie 1 wydruku): *„Przy 25 kursantach płacicie teraz ok. 550 zł/mies., tutaj macie wszystko za stałe 149 zł/mies. lub 7,90 zł za kod bez abonamentu.”*
* **2:30 – 3:00 (Zamknięcie bez ryzyka):**
  * *„Te 10 kodów z kartki już działa. Niech instruktorzy dadzą je dziś nowym kursantom. Jeśli za tydzień zobaczy Pan, że kursanci chwalą AI Instruktora i mniej mylą się na mieście, włączamy pakiet dla całej szkoły w 3 minuty. O której mogę wpaść / zadzwonić w czwartek zapytać, jak się sprawdziły?”*

### 2.4. Gotowe Odpowiedzi na 5 Najczęstszych Obiekcji Właścicieli OSK

| Obiekcja właściciela OSK | Gotowa odpowiedź (skuteczna, bez wchodzenia w spór) |
| :--- | :--- |
| **1. „Mamy już ZdamyTo / Grupę Image i jesteśmy przyzwyczajeni.”** | *„Rozumiem, to bardzo popularne systemy. Różnica jest w dwóch miejscach: po pierwsze, u nas nie płaci Pan 20–30 zł za każdego kursanta — ma Pan nielimitowane kody za stałe 149 zł/mies. albo po 7,90 zł. Po drugie, w środku jest **AI Instruktor**, który po błędzie tłumaczy kursantowi przepis krok po kroku po polsku, ukraińsku, angielsku i niemiecku, więc instruktor na jazdach nie musi tłumaczyć podstaw od zera. Proszę przetestować te 10 darmowych kodów równolegle z obecnym systemem i porównać, z czego kursanci wolą korzystać.”* |
| **2. „Nie mam czasu zmieniać systemu i uczyć się nowego panelu.”** | *„Dlatego nie musi Pan nic przenosić na siłę. Wdrożenie trwa 3 minuty: wpisuje Pan nazwę szkoły i klika „Generuj kody” — można je nawet pobrać jako gotowy arkusz z kodami QR do cięcia nożyczkami lub wysłać kursantowi jednym kliknięciem na SMS/WhatsApp. A kursanci ze starych grup mogą spokojnie dokończyć tamten system, nowe grupy puszcza Pan już tutaj.”* |
| **3. „A co na to kontrola ze Starostwa? Czy e-wykłady i protokoły są legalne?”** | *„System jest zaprojektowany pod wymogi art. 23 ustawy o kierujących pojazdami i Rozporządzenia: ma wbudowany **Anti-Skip Timer**, który pauzuje licznik, gdy kursant zminimalizuje okno lub odejdzie od ekranu na 90 sekund, więc nie da się przeklikać 30 godzin. Po egzaminie wewnętrznym (rygor 68/74 pkt) generuje się pełny **Protokół A4 z tabelą wszystkich 32 pytań**, a w zakładce Teczka Kontrolna Starostwa pobiera Pan jednym kliknięciem kompletny rejestr grup i protokołów do wpięcia w segregator.”* |
| **4. „Czy to działa na naszych starych laptopach w sali wykładowej i w trybie Kiosk?”** | *„Tak — aplikacja działa bezpośrednio w zwykłej przeglądarce internetowej (Chrome / Edge / Safari) jako lekkie PWA, więc nie trzeba nic instalować ani kupować nowego sprzętu. Co więcej, w trybie **Kiosk (`/osk/kiosk`)** ma Pan blokadę na PIN instruktora (`1234`), więc kursant w biurze nie wyjdzie z egzaminu na YouTube, a klawiatura działa identycznie jak w WORD (`T/N`, `A/B/C`, `Spacja`).”* |
| **5. „Kursanci i tak uczą się tylko na telefonach / Ukraińcy nie rozumieją naszych przepisów.”** | *„Każdy kod działa zarówno na telefonie (iOS / Android), jak i na laptopie 16:9 — kursant może zsynchronizować postęp jednym kodem QR między telefonem a komputerem (`/osk/device-sync`). A dla kursantów z Ukrainy, Niemiec czy anglojęzycznych mamy 100% bazy 3549 pytań i wyjaśnień w 4 językach (`PL/EN/DE/UA`) plus dwujęzyczny słownik 100 komend egzaminatora WORD (`/osk/glossary`), żeby zdawali za pierwszym razem.”* |

---

## 3. 3 Gotowe Szablony Wiadomości Cold-Email / SMS / Messenger do Szkół Jazdy

### Szablon 1: Cold-Email (do właściciela / biura OSK)

```text
Temat: 10 darmowych kodów PRO (testy WORD 2026) z logo [Nazwa OSK] + oszczędność ok. 400 zł/mies.

Dzień dobry Panie/Pani [Imię lub „Kierowniku”],

prowadząc OSK przy 20–30 kursantach miesięcznie, wydają Państwo prawdopodobnie ok. 500–650 zł miesięcznie na kody dostępu do testów (licząc po 20–25 zł od osoby).

Stworzyliśmy polską platformę B2B dla szkół jazdy (Nauka Jazdy – Platforma OSK), w której:
1. Koszt jest stały: 149 zł/mies. bez limitu kursantów (lub pakiety hurtowe od 7,90 zł za kod 90-dniowy, bez wygasania).
2. Kursant dostaje pełną bazę 3549 oficjalnych pytań WORD 2026 (PL/EN/DE/UA), 359 znaków SVG 1:1, AI Instruktora tłumaczącego błędy oraz symulator placu manewrowego i kontrolek.
3. Biuro OSK otrzymuje gotowy Panel Instruktora, tryb Kiosk na laptopa oraz automatyczne Protokoły Egzaminu Wewnętrznego A4 i E-Wykłady 30h z timerem art. 23 gotowe pod kontrolę Starostwa.

Nie namawiam na słowo — przygotowałem dla [Nazwa OSK] 10 pełnych, 90-dniowych kodów PRO z Państwa nazwą szkoły do przetestowania całkowicie za darmo z obecnymi kursantami.

Wszystkie ekrany i kalkulator oszczędności mogą Państwo zobaczyć od razu bez logowania tutaj:
👉 [LINK_DO_APLIKACJI]/dla-szkol-jazdy

Czy mogę przesłać w kolejnym mailu gotowy plik PDF z 10 kodami QR do wydruku w biurze, albo podjechać na 3 minuty w tym tygodniu?

Pozdrawiam serdecznie,
[Twoje Imię i Nazwisko]
[Twój Numer Telefonu]
[Link do /dla-szkol-jazdy]
```

### Szablon 2: SMS (krótki, do właściciela OSK po sprawdzeniu numeru w Google Maps)

```text
Dzień dobry Panie [Imię], tu [Twoje Imię]. Wspieram szkoły jazdy w [Miasto] – mamy polską platformę testów WORD 2026 + e-wykłady 30h + protokoły A4 dla OSK za stałe 149 zł/mies. bez limitu kursantów (zamiast 20-30 zł/os.). Przygotowałem dla [Nazwa OSK] 10 darmowych kodów PRO 90-dniowych dla kursantów na próbę. Mogę podesłać link do testów i wyceny?
```

### Szablon 3: Wiadomość na Messenger / Facebook FanPage Szkoły Jazdy

```text
Cześć! 👋 Widzę, że świetnie prowadzicie szkolenia w [Nazwa OSK] i pomyślałem, że może Was zainteresować duża oszczędność na testach dla kursantów.

Zbudowaliśmy kompletną platformę B2B dla szkół jazdy:
✅ Oficjalne testy WORD 2026 (PL/EN/DE/UA) + AI Instruktor tłumaczący błędy
✅ 30h e-wykładów z zegarem art. 23 + gotowe protokoły A4 do teczki dla Starostwa
✅ Cena: stałe 149 zł/mies. bez limitu kursantów (lub pakiety kodów od 7,90 zł/szt.)

Chciałbym wrzucić Wam na próbę **10 darmowych kodów PRO na 90 dni z nazwą Waszej szkoły** (w PDF z kodami QR do wręczenia kursantom w biurze) — zero zobowiązań.
Możecie zerknąć jak to wygląda na żywo tutaj: [LINK_DO_APLIKACJI]/dla-szkol-jazdy

Komu mogę wysłać paczkę startową 10 kodów? 🚗
```

---

## 4. Ściągawka Wszystkich Linków, PIN-ów i Skrótów w Aplikacji

### 4.1. Bezpośrednie Trasy URL (Web / PWA)

| Ścieżka URL | Ekran / Moduł | Do czego służy (kiedy otwierać) |
| :--- | :--- | :--- |
| **`/dla-szkol-jazdy`** | `OskB2bLandingPageScreen` | **Publiczny Landing Page B2B** (dostępny bez logowania i onboardingu) — wysyłaj w mailach i na Messengerze; zawiera kalkulator oszczędności i generator 10 kodów testowych. |
| **`/osk-b2b`** | `OskB2bSalesPitchDemoScreen` | Ekran prezentacji handlowej na laptopie z tabelą porównawczą 1:1 i szybkimi przejściami do Demo, Oferty i Protokołów. |
| **`/osk-b2b/proposal`** | `OskSalesProposalGeneratorScreen` | **Generator Spersonalizowanej Oferty A4** — wpisz nazwę szkoły przed spotkaniem i wydrukuj 2-stronicową ofertę z 10 działającymi kodami QR. |
| **`/osk-b2b/checkout`** | `OskB2bOrderCheckoutScreen` | **Samoobsługowe Zamówienie B2B** — wybór planu, walidacja NIP, generowanie Proformy / Rachunku B2B A4 oraz Umowy RODO art. 28 z SHA-256. |
| **`/osk-admin`** | `OskAdminPortalScreen` | **Panel Administracyjny Kierownika / Instruktora OSK (16:9)** — zarządzanie kursantami, paczkami kodów (1–100 szt.), grupami, grafikiem, analityką błędów i Teczką Starostwa. |
| **`/osk/kiosk`** | `KioskExamStationScreen` | **Tryb Kiosk (Stanowisko w Biurze OSK)** — egzamin wewnętrzny bez wychodzenia z aplikacji przez kursanta, z blokadą PIN instruktora i rejestrem biurowym. |
| **`/osk/protocol`** | `OskExamProtocolScreen` | **Generator Protokołów Egzaminu Wewnętrznego A4** — podgląd i eksport HTML/A4 (5 sekcji, tabela 32 pytań, suma SHA-256, Raport Diagnostyczny AI). |
| **`/osk/course`** | `OskCourseRoadmapScreen` | Ścieżka kursanta *„Twój Kurs OSK – Przepustka do Auta”* (15 modułów 30h z Anti-Skip Timerem, Top 100 Pułapek, Egzamin Wewnętrzny). |
| **`/osk/training-card`** | `OskStudentTrainingCardScreen` | Elektroniczna Karta Przeprowadzonych Zajęć Teoretycznych (30h) i Praktycznych (30h) z eksportem A4. |
| **`/osk/car-pass`** | `OskCarPassQrScreen` | Cyfrowa *„Przepustka do Auta”* kursanta z hologramem, kodem QR i wskazówkami AI dla instruktora przed jazdą. |
| **`/osk/device-sync`** | `OskDeviceSyncScreen` | Błyskawiczne parowanie Telefon ↔ Laptop kursanta za pomocą kodu QR (`OSK-SYNC-...`). |
| **`/osk/glossary`** | `OskLegalGlossaryScreen` | Dwujęzyczny słownik 100 pojęć i komend egzaminatora WORD (`PL ↔ UA/EN/DE`). |
| **`/osk/yard-simulator`** | `OskManeuveringYardSimulatorScreen` | Interaktywny Symulator Placu Manewrowego WORD (Łuk 2D, Górka 0,2 m, Tabela 12 błędów). |
| **`/osk/voice-examiner`** | `OskVoiceExaminerSimulatorScreen` | AI Egzaminator Głosowy na Placu Manewrowym (pod maską + światła + kolejność przygotowania). |
| **`/osk/dashboard-lights`** | `OskDashboardWarningLightsSimulatorScreen` | Wirtualny Kokpit WORD — 32 kontrolki deski rozdzielczej + quiz 10 pytań. |
| **`/osk/word-cars`** | `OskWordExamCarsGuideScreen` | Atlas Samochodów Egzaminacyjnych WORD w Polsce (5 modeli, komora silnika 1:1, wymiary). |

### 4.2. Kody PIN i Dostępy Domyślne (Demo / Biuro)

* **Panel Administracyjny OSK (`/osk-admin`):**
  * Tryb **1-Click Live Demo** (25 realistycznych kursantów, grupy, wykresy i historia): przycisk na ekranie logowania lub PIN **`2026`** (`OskAdminStateService.defaultDemoPin`).
* **Tryb Kiosk w Biurze OSK (`/osk/kiosk`):**
  * Domyślny **PIN Instruktora** odblokowujący wyjście z Kiosku i ustawienia: **`1234`** (`KioskStationConfig.defaultPin`) — instruktor może go zmienić w ustawieniach Kiosku.
* **Przykładowy format generowanych kodów dostępu dla kursantów:**
  * `OSK-<KOD_SZKOŁY>-B90-<HMAC>` (kryptograficzny voucher aktywujący PRO na 90 dni + co-branding szkoły).

### 4.3. Skróty Klawiszowe na Laptopach (`>= 1024 px`)

* **Egzamin WORD 1:1 & Nauka (`ExamKeyboardShortcutsController`):**
  * `T` / `1` / `←` — odpowiedź **TAK** (lub powrót do poprzedniego slajdu w e-wykładach),
  * `N` / `2` / `→` — odpowiedź **NIE** (lub przejście do następnego slajdu),
  * `A` / `B` / `C` — wybór odpowiedzi w pytaniach specjalistycznych,
  * `Spacja` / `Enter` — zatwierdzenie i przejście do następnego pytania (z ochroną debounce `350 ms`),
  * `I` — otwarcie **AI Instruktora**,
  * `R` — odczyt pytania przez lektora **TTS**.
* **Tablica Wykładowcy OSK na Rzutniku 16:9 (`ClassroomBoardScreen`):**
  * Szybkie wyszukiwanie kodów znaków z klawiatury (np. `D-1`, `T-6a`, `B-20`), wskaźnik laserowy, flamaster i przełącznik wysokiego kontrastu rzutnika.

---

## 5. Checklista Szybkiego Wdrożenia Nowego OSK (5 Minut po Sprzedaży)

1. **Utwórz / skonfiguruj profil szkoły** w `/osk-admin` (zakładka Ustawienia): wpisz nazwę OSK, miasto, telefon, e-mail, kolor akcentu i link do opinii Google Maps (do modułu poleceń 5★).
2. **Wygeneruj pierwszą paczkę kodów** w zakładce Generator Kodów (`10` darmowych lub `20–100` z pakietu) i pobierz **Arkusz A4 do cięcia z QR** lub plik CSV.
3. **Skonfiguruj 1. grupę kursową** (np. `B-2026/12 Dzienna`), żeby kursanci widzieli harmonogram 15 bloków po 2h.
4. **Wystaw dokument rozliczeniowy** w `/osk-b2b/checkout` (Rachunek bez VAT z działalności nierejestrowanej lub Faktura JDG) + wygeneruj Umowę RODO art. 28 PDF/HTML.
5. **Ustaw przypomnienie po 7 dniach:** krótki telefon do właściciela OSK z pytaniem, ilu kursantów aktywowało kod i czy potrzebują kolejnej paczki lub przejścia na abonament nielimitowany `149 zł / mies.`.
