# 🌐 Wdrożenie Wersji Web dla OSK (`OSK_WEB_DEPLOYMENT.md`)

Kompletna instrukcja budowy i publikacji produkcyjnej aplikacji **Nauka Jazdy — Edycja OSK & WORD 2026** (`Flutter Web`) na darmowym hostingu z obsługą własnej domeny (`https://twojadomena.pl`), certyfikatu SSL i trybu offline PWA dla laptopów w salach wykładowych.

---

## 1. Budowa i weryfikacja paczki produkcyjnej

Przed publikacją uruchom zautomatyzowany skrypt budujący, który weryfikuje czystość kodu (`flutter analyze`), kompletność 359 znaków w `assets/road_signs_pl.json` i `assets/signs_svg/`, kompiluje `flutter build web --release` oraz sprawdza obecność wszystkich artefaktów w `build/web/`:

```bash
./tool/build_osk_web_release.sh
```

---

## 2. Publikacja krok po kroku (3 komendy)

Wybierz jeden z darmowych hostingów poniżej. Po wdrożeniu podepnij własną domenę (np. `twojadomena.pl` lub subdomenę `kurs.twojadomena.pl`) w panelu dostawcy (rekord `CNAME` lub `A` z automatycznym certyfikatem SSL).

### Opcja A: Firebase Hosting (zalecana — natywna obsługa PWA i cache)

1. Zaloguj się do konta Google i zainicjuj hosting (wskaż katalog publiczny `build/web`, wybierz *Configure as a single-page app*: **No**, ponieważ aplikacja używa bezpiecznego hash-routingu `/#/...`):
   ```bash
   npx firebase-tools login && npx firebase-tools init hosting
   ```
2. Zbuduj produkcyjną paczkę webową:
   ```bash
   ./tool/build_osk_web_release.sh
   ```
3. Opublikuj aplikację na produkcji (własną domenę dodasz w **Firebase Console → Hosting → Add custom domain**):
   ```bash
   npx firebase-tools deploy --only hosting
   ```

### Opcja B: Cloudflare Pages (nielimitowany transfer, darmowy SSL)

1. Zaloguj się do Cloudflare z terminala:
   ```bash
   npx wrangler login
   ```
2. Zbuduj produkcyjną paczkę webową:
   ```bash
   ./tool/build_osk_web_release.sh
   ```
3. Wdróż katalog `build/web` na Cloudflare Pages (własną domenę podepniesz w **Cloudflare Dashboard → Workers & Pages → Custom domains**):
   ```bash
   npx wrangler pages deploy build/web --project-name=nauka-jazdy-osk
   ```

### Opcja C: Netlify (alternatywnie)

```bash
./tool/build_osk_web_release.sh && npx netlify-cli deploy --prod --dir=build/web
```

---

## 3. Bezpośrednie linki do dystrybucji

Po podpięciu domeny `twojadomena.pl` udostępniaj poniższe bezpośrednie adresy URL (aplikacja wykorzystuje hash-routing Flutter Web, dzięki czemu każdy link otwiera się bezpośrednio na właściwym ekranie bez dodatkowej konfiguracji serwera HTTP):

| Grupa docelowa | Przeznaczenie | Bezpośredni link URL |
| :--- | :--- | :--- |
| **Kursanci OSK** | Nauka pytań WORD 2026, wykłady i egzaminy na laptopie | `https://twojadomena.pl/` |
| **Sala wykładowa OSK** | Stanowiska komputerowe w biurze/sali (Tryb Kiosku z PIN-em instruktora) | `https://twojadomena.pl/#/osk/kiosk` |
| **Właściciele szkół jazdy (B2B)** | Publiczna oferta współpracy, kalkulator oszczędności i 10 kodów PRO | `https://twojadomena.pl/#/dla-szkol-jazdy` |
| **Kierownicy i instruktorzy OSK** | Panel Administracyjny OSK (kursanci, vouchery QR, analityka, teczka Starostwa) | `https://twojadomena.pl/#/osk-admin` |

---

## 4. Optymalizacja pamięci podręcznej przeglądarki (Cache-Control)

Dla maksymalnej szybkości ładowania na laptopach kursantów oraz natychmiastowego wdrażania aktualizacji pytań WORD 2026 skonfiguruj nagłówki HTTP na hostingu:

- **`index.html`, `flutter_bootstrap.js`, `manifest.json`**: `Cache-Control: no-cache, no-store, must-revalidate` (przeglądarka zawsze pobiera najnowszą wersję aplikacji).
- **`assets/**`, `canvaskit/**`, `*.wasm`, `*.svg`**: `Cache-Control: public, max-age=31536000, immutable` (natychmiastowy start z lokalnego cache przeglądarki).
