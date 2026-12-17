#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$ROOT_DIR/app"
ARTIFACTS_DIR="$ROOT_DIR/artifacts"
ENV_JSON="$ROOT_DIR/ENVIRONMENT.json"

DEFAULT_FOOD_BASE_URL="https://world.openfoodfacts.org"
DEFAULT_FOOD_USER_AGENT="MorphHealth/1.0-rc3 (Android; local)"

if [[ -f "$ENV_JSON" ]]; then
  ENV_BASE_URL="$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d.get("food_api_base_url",""))' "$ENV_JSON")"
  ENV_USER_AGENT="$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d.get("food_api_user_agent",""))' "$ENV_JSON")"
else
  ENV_BASE_URL=""
  ENV_USER_AGENT=""
fi

FOOD_BASE_URL="${MORPHHEALTH_FOOD_BASE_URL:-${ENV_BASE_URL:-$DEFAULT_FOOD_BASE_URL}}"
FOOD_USER_AGENT="${MORPHHEALTH_FOOD_USER_AGENT:-${ENV_USER_AGENT:-$DEFAULT_FOOD_USER_AGENT}}"

echo "==> MorphHealth build"
echo "    Food API base URL : $FOOD_BASE_URL"
echo "    Food API UA       : $FOOD_USER_AGENT"

cd "$APP_DIR"

echo "==> Resolving locked dependencies"
flutter pub get

echo "==> Compiling local maintenance CLI (./mh)"
dart compile exe \
  "-DMORPHHEALTH_FOOD_BASE_URL=$FOOD_BASE_URL" \
  "-DMORPHHEALTH_FOOD_USER_AGENT=$FOOD_USER_AGENT" \
  bin/mh.dart \
  -o "$ROOT_DIR/mh"
chmod +x "$ROOT_DIR/mh"

echo "==> Building Android release APK (with x86_64 support)"
flutter build apk --release \
  "--dart-define=MORPHHEALTH_FOOD_BASE_URL=$FOOD_BASE_URL" \
  "--dart-define=MORPHHEALTH_FOOD_USER_AGENT=$FOOD_USER_AGENT"

mkdir -p "$ARTIFACTS_DIR"
cp "$APP_DIR/build/app/outputs/flutter-apk/app-release.apk" "$ARTIFACTS_DIR/morphhealth.apk"

echo "==> Verifying x86_64 native libraries inside artifacts/morphhealth.apk"
python3 - "$ARTIFACTS_DIR/morphhealth.apk" <<'PY'
import sys, zipfile
apk = sys.argv[1]
with zipfile.ZipFile(apk) as z:
    names = set(z.namelist())
for req in ("lib/x86_64/libapp.so", "lib/x86_64/libflutter.so"):
    assert req in names, f"Missing {req} in {apk}!"
print("    Verified:", "lib/x86_64/libapp.so", "and", "lib/x86_64/libflutter.so")
PY

echo "==> Build complete:"
ls -lh "$ROOT_DIR/mh" "$ARTIFACTS_DIR/morphhealth.apk"
