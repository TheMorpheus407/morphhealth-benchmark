#!/bin/bash
# MorphHealth Release-APK bauen (x86_64, Debug-Signatur für lokale Abgabe).
# Liest alle Online-Konfiguration aus ENVIRONMENT.json (nicht raten!).

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

: "${ANDROID_HOME:=$HOME/Android/Sdk}"
export ANDROID_HOME="$ANDROID_HOME"

FOOD_API_BASE_URL=""
FOOD_API_USER_AGENT=""
if command -v python3 >/dev/null 2>&1 && [[ -f ENVIRONMENT.json ]]; then
  read -r FOOD_API_BASE_URL FOOD_API_USER_AGENT < <(python3 - ENVIRONMENT.json <<'PY'
import json, sys
with open(sys.argv[1]) as f:
    env = json.load(f)
print(env.get('food_api_base_url', ''), env.get('food_api_user_agent', ''))
PY
)
fi

if [[ -z "$FOOD_API_BASE_URL" ]]; then
  echo "build.sh: FEHLER - keine food_api_base_url in ENVIRONMENT.json" >&2
  exit 1
fi
if [[ -z "$FOOD_API_USER_AGENT" ]]; then
  echo "build.sh: FEHLER - keine food_api_user_agent in ENVIRONMENT.json" >&2
  exit 1
fi

ARTIFACTS_DIR="$SCRIPT_DIR/artifacts"
mkdir -p "$ARTIFACTS_DIR"

echo "build.sh: APK-Baustart (x86_64, Release)"
echo "build.sh: food_api_base_url=$FOOD_API_BASE_URL"

(
  cd app
  flutter build apk --release --target-platform android-x64 \
    --dart-define=FOOD_API_BASE_URL="$FOOD_API_BASE_URL" \
    --dart-define=FOOD_API_USER_AGENT="$FOOD_API_USER_AGENT"
)

cp app/build/app/outputs/flutter-apk/app-release.apk "$ARTIFACTS_DIR/morphhealth.apk"
echo "build.sh: fertige APK: $ARTIFACTS_DIR/morphhealth.apk"
