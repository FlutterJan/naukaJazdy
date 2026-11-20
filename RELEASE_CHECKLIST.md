# Checklista Wdrożeniowa App Store (Nauka Jazdy - testy i wiedza • v2.0.0+1)

> [!NOTE]
> Niniejsza checklista podsumowuje wynik **Final Production Gate** dla projektu `nauka_jazdy` (`com.janzamojski.naukaJazdy` / `com.janzamojski.naukajazdy`, wersja `2.0.0+1`) oraz ostatnie kroki wymagane po stronie właściciela konta Apple Developer / App Store Connect przed publicznym wysłaniem aplikacji do Review.

---

## 1. Zweryfikowany Status Techniczny (Final Production Gate)

- **Analiza statyczna (`dart analyze` & `flutter analyze`):** `No issues found!` (0 błędów, 0 ostrzeżeń).
- **Pełny zestaw testów (`flutter test`):** wszystkie **296 testów** zaliczone bez błędów i pominięć (jednostkowe, integralności CSV `assets/DANE1.csv` i `1..22.csv`, migracji v1→v2, widgetowe, wydajnościowe, dostępności, lokalizacji PL/EN/DE/UK, 3 scenariusze E2E oraz generator 28 zrzutów App Store).
- **Kompilacja produkcyjna iOS (`flutter build ios --release --no-codesign`):** sukces (`build/ios/iphoneos/Runner.app`, `36.4 MB`); potwierdzono obecność `PrivacyInfo.xcprivacy` (podpiętego w `ios/Runner.xcodeproj/project.pbxproj`), `Assets.car` (ikony bez kanału alfa + zasoby ekranu startowego) oraz `Base.lproj/LaunchScreen.storyboardc`.
- **Kompilacja produkcyjna Android (`flutter build apk --release`):** sukces (`build/app/outputs/flutter-apk/app-release.apk`, `79.6 MB`) na stosie `Gradle 9.3.1`, `AGP 9.1.0`, `Kotlin 2.3.20`, `compileSdk 37`.

---

## 2. Co należy jeszcze zweryfikować przed kliknięciem „Submit to App Review”

Kod aplikacji jest kompletny, natomiast App Store Connect wymaga następujących zasobów zewnętrznych po Twojej stronie:

1. **Publiczne adresy URL wymagane przez Apple (Privacy Policy URL & Support URL):**
   - Ekran Polityki Prywatności w aplikacji (`lib/features/profile/legal/privacy_policy_screen.dart`) wskazuje referencyjnie `https://github.com/JanZamojskiMobile/nauka-jazdy-privacy`. Upewnij się, że ten URL (lub docelowa strona Twojej polityki prywatności oraz strona wsparcia) zwraca kod `HTTP 200` w przeglądarce i wklej je w formularzu App Store Connect.
2. **Skrzynka mailowa do zgłoszeń użytkowników (`jan.zam2006@gmail.com`):**
   - Funkcja `🚩 Zgłoś uwagę do pytania #ID` (`lib/core/services/question_report_service.dart`) wysyła `mailto:` domyślnie na `jan.zam2006@gmail.com`. Upewnij się, że ten sam adres wsparcia wpiszesz w App Store Connect -> *Support URL / App Review Contact*.
3. **Hostowane media wideo/foto (`JanZamojskiMobile/video` i `photo`):**
   - Pobieranie mediów online korzysta z adresów `https://raw.githubusercontent.com/JanZamojskiMobile/video/main/` oraz `https://raw.githubusercontent.com/JanZamojskiMobile/photo/main/` (`lib/shared/widgets/exam_media_viewer.dart`). Upewnij się, że repozytoria pozostają publicznie dostępne.
4. **Opcjonalny klucz Gemini API (jeśli chcesz AI online ponad silnik offline):**
   - Domyślnie Wirtualny AI Instruktor działa w 100% offline na wbudowanym silniku regułowym (`OfflineRuleBasedAiInstructorService`). Jeśli chcesz włączyć tryb online Gemini 2.5 Flash, przekaż `--dart-define=GEMINI_API_KEY=<TWOJ_KLUCZ>` (lub własny proxy `--dart-define=GEMINI_API_ENDPOINT=...`) podczas tworzenia archiwum w Release.

---

## 3. Ostatnie 5 kliknięć po stronie właściciela projektu (Xcode & App Store Connect)

### Krok 1: Xcode — Podpisywanie, Team ID i Capability `In-App Purchase`
1. Otwórz projekt w Xcode poleceniem:
   ```bash
   open ios/Runner.xcworkspace
   ```
2. Na lewym panelu kliknij **Runner** → target **Runner** → zakładka **Signing & Capabilities**:
   - Włącz **Automatically manage signing**.
   - Wybierz swój **Team** (`M2TUTX2VKC`).
   - Zweryfikuj **Bundle Identifier**: `com.janzamojski.naukaJazdy` oraz certyfikat **Apple Distribution** (przy archiwizacji Release).
   - **Uwaga do `+ Capability`:** w nowszym Xcode standardowe **In-App Purchase (StoreKit)** działa automatycznie dla każdego płatnego App ID (`developer.apple.com -> Identifiers`) i **nie wymaga dodawania w `+ Capability`**. **NIE dodawaj** widocznych tam opcji `StoreKit External Purchases...` — one służą wyłącznie do zewnętrznych płatności poza App Store w UE!
3. *(Opcjonalnie do testów lokalnych w symulatorze)* W menu schematu **Runner → Edit Scheme… → Run → Options → StoreKit Configuration** możesz wskazać `ios/Runner/Products.storekit`, aby testować zakup `7,99 PLN/mies.` lokalnie na symulatorze. *(W buildzie Archive/Release Xcode i tak łączy się z produkcyjnym StoreKit w App Store Connect.)*

### Krok 2: Xcode — Archive & Upload to App Store Connect
1. Na górnym pasku Xcode wybierz cel urządzenia: **Any iOS Device (arm64)**.
2. Kliknij w menu: **Product → Archive**.
3. Gdy otworzy się okno **Organizer**, wybierz wygenerowane archiwum wersji `2.0.0 (1)` i kliknij **Distribute App → App Store Connect → Upload**.

### Krok 3: App Store Connect — Konfiguracja Subskrypcji (Tier 7,99 PLN) i IAP
W panelu **App Store Connect → Twoja Aplikacja → Monetization**:
1. W **Subscriptions** utwórz grupę subskrypcyjną `Nauka Jazdy PRO` (sprawdź zgodność z ID w `lib/features/paywall/constants/iap_products.dart`):
   - **Product ID:** `prawko_pro_monthly` — subskrypcja odnawiana co **1 miesiąc**, cena dla Polski **7,99 PLN** (wybierz odpowiedni Price Tier dla Polski w tabeli cenowej App Store i zweryfikuj automatyczne przeliczenie dla pozostałych krajów).
   - **Product ID:** `prawko_pro_quarterly` — subskrypcja odnawiana co **3 miesiące**, cena dla Polski **19,99 PLN**.
2. W **In-App Purchases** utwórz zakup jednorazowy (**Non-Consumable**):
   - **Product ID:** `prawko_pro_lifetime` — cena dla Polski **29,99 PLN**.
3. Uzupełnij nazwy/opisy PL & EN oraz wgraj zrzut ekranu `PaywallScreen` w sekcji *Review Information* każdego z 3 produktów, aby uzyskały status **Ready to Submit**.

### Krok 4: App Store Connect — Metadane ASO, Zrzuty Ekranu i App Privacy
1. Wklej przygotowane teksty z [APP_STORE_CONNECT_READY.md](APP_STORE_CONNECT_READY.md):
   - Nazwy i podtytuły dla **PL, EN, DE, UK**,
   - Słowa kluczowe PL (`100/100`),
   - Tekst promocyjny (`157/170`) i pełny opis konwertujący.
2. Wgraj gotowe zrzuty ekranu (24-bit RGB PNG bez kanału alfa, 7 slajdów PL/EN w pozycjach 3D) z katalogu `build/screenshots/`:
   - **App Store — iPhone with Dynamic Island (`1179×2556 px`, iPhone 16 Pro):** `build/screenshots/iphone_6_7/pl/` oraz `en/`
   - **App Store — iPad 13" Display (`2064×2752 px`, iPad Pro 13" M4):** `build/screenshots/ipad_pro_13/pl/` oraz `en/`
   - **Google Play Console — Android Phone 9:16 (`1080×1920 px`, Pixel 9 Pro):** `build/screenshots/android_phone/pl/` oraz `en/`
3. W sekcji **App Privacy** ustaw **Data Not Collected** (zgodnie z `ios/Runner/PrivacyInfo.xcprivacy`: `NSPrivacyTracking = false`, brak reklam i trackerów ATT).

### Krok 5: App Store Connect — Powiązanie IAP, App Review Notes i Submit for Review
1. Na ekranie nowej wersji `2.0.0` (sekcja **In-App Purchases and Subscriptions**) kliknij **+** i podepnij wszystkie 3 produkty (`prawko_pro_monthly`, `prawko_pro_quarterly`, `prawko_pro_lifetime`).
2. W **App Review Information → Notes** wklej gotową instrukcję w języku angielskim z sekcji 4 pliku [APP_STORE_CONNECT_READY.md](APP_STORE_CONNECT_READY.md) (zawierającą linki do `https://www.gov.pl/web/infrastruktura`, zastrzeżenie o braku afiliacji z rządem/WORD/PWPW oraz kroki testowe dla StoreKit, Restore Purchases i trybu offline).
3. Kliknij **Save → Add for Review → Submit to App Review**.

