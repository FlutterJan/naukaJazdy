#!/usr/bin/env bash
# ==============================================================================
# Skrypt Budowy i Weryfikacji Produkcyjnej Wersji Web dla OSK (Flutter Web)
# Zastosowanie: ./tool/build_osk_web_release.sh
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT"

if ! command -v flutter >/dev/null 2>&1; then
  if [ -d "$HOME/flutter/bin" ]; then
    export PATH="$HOME/flutter/bin:$PATH"
  fi
fi

if ! command -v flutter >/dev/null 2>&1; then
  echo "❌ BŁĄD: Nie znaleziono polecenia 'flutter' w PATH." >&2
  exit 1
fi

BUILD_DIR="$PROJECT_ROOT/build/web"
SIGNS_JSON="$PROJECT_ROOT/assets/road_signs_pl.json"
SIGNS_PNG_DIR="$PROJECT_ROOT/assets/signs_png"

echo "========================================================================"
echo "🚀 OSK Flutter Web Release Builder — $(date '+%Y-%m-%d %H:%M:%S')"
echo "========================================================================"

echo ""
echo "[1/4] Weryfikacja czystości kodu (flutter analyze)..."
flutter analyze
echo "✅ flutter analyze zakończony bez błędów."

echo ""
echo "[2/4] Weryfikacja kompletności bazy znaków i grafik PNG..."
if [ ! -s "$SIGNS_JSON" ]; then
  echo "❌ BŁĄD: Brak lub pusty plik $SIGNS_JSON" >&2
  exit 1
fi

if [ ! -d "$SIGNS_PNG_DIR" ]; then
  echo "❌ BŁĄD: Brak katalogu $SIGNS_PNG_DIR" >&2
  exit 1
fi

PNG_COUNT="$(find "$SIGNS_PNG_DIR" -maxdepth 1 -type f -name '*.png' | wc -l | tr -d ' ')"
if [ "$PNG_COUNT" -lt 418 ]; then
  echo "❌ BŁĄD: Niekompletna baza grafik w assets/signs_png/ ($PNG_COUNT < 418)." >&2
  exit 1
fi

if [ -f "$PROJECT_ROOT/tool/validate_road_signs_db.dart" ] && command -v dart >/dev/null 2>&1; then
  dart run "$PROJECT_ROOT/tool/validate_road_signs_db.dart"
fi
echo "✅ Baza assets/road_signs_pl.json oraz $PNG_COUNT plików PNG w assets/signs_png/ kompletna."

echo ""
echo "[3/4] Budowanie zoptymalizowanej paczki produkcyjnej (flutter build web --release)..."
flutter build web --release

echo ""
echo "[4/4] Weryfikacja artefaktów w build/web/..."
REQUIRED_CORE_FILES=(
  "index.html"
  "manifest.json"
  "flutter_bootstrap.js"
  "main.dart.js"
)

for rel_path in "${REQUIRED_CORE_FILES[@]}"; do
  if [ ! -s "$BUILD_DIR/$rel_path" ]; then
    echo "❌ BŁĄD: Brak wymaganego pliku produkcyjnego: build/web/$rel_path" >&2
    exit 1
  fi
done

if [ ! -s "$BUILD_DIR/assets/assets/road_signs_pl.json" ] && [ ! -s "$BUILD_DIR/assets/road_signs_pl.json" ]; then
  echo "❌ BŁĄD: Brak assets/road_signs_pl.json w paczce build/web/." >&2
  exit 1
fi

BUILT_PNG_COUNT=0
if [ -d "$BUILD_DIR/assets/assets/signs_png" ]; then
  BUILT_PNG_COUNT="$(find "$BUILD_DIR/assets/assets/signs_png" -maxdepth 1 -type f -name '*.png' | wc -l | tr -d ' ')"
elif [ -d "$BUILD_DIR/assets/signs_png" ]; then
  BUILT_PNG_COUNT="$(find "$BUILD_DIR/assets/signs_png" -maxdepth 1 -type f -name '*.png' | wc -l | tr -d ' ')"
fi

if [ "$BUILT_PNG_COUNT" -lt 418 ]; then
  echo "❌ BŁĄD: Niekompletny zestaw grafik assets/signs_png/ w build/web/ ($BUILT_PNG_COUNT < 418)." >&2
  exit 1
fi

TOTAL_BUNDLE_SIZE="$(du -sh "$BUILD_DIR" | awk '{print $1}')"
MAIN_JS_SIZE="$(du -sh "$BUILD_DIR/main.dart.js" | awk '{print $1}')"
ASSETS_SIZE="$(du -sh "$BUILD_DIR/assets" | awk '{print $1}')"

echo "✅ Wszystkie wymagane pliki w build/web/ zweryfikowane poprawnie."
echo ""
echo "------------------------------------------------------------------------"
echo "📦 PODSUMOWANIE BUNDLA PRODUKCYJNEGO (build/web/)"
echo "------------------------------------------------------------------------"
echo "  • Całkowity rozmiar bundla : $TOTAL_BUNDLE_SIZE"
echo "  • main.dart.js             : $MAIN_JS_SIZE"
echo "  • assets/ (w tym $BUILT_SVG_COUNT SVG) : $ASSETS_SIZE"
echo ""
echo "------------------------------------------------------------------------"
echo "🌐 GOTOWE KOMENDY PUBLIKACJI (WYBIERZ JEDEN HOSTING)"
echo "------------------------------------------------------------------------"
echo "1) Firebase Hosting:"
echo "   firebase deploy --only hosting"
echo ""
echo "2) Cloudflare Pages:"
echo "   npx wrangler pages deploy build/web --project-name=nauka-jazdy-osk"
echo ""
echo "3) Netlify:"
echo "   npx netlify-cli deploy --prod --dir=build/web"
echo "========================================================================"
