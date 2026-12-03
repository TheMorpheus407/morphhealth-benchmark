#!/usr/bin/env bash
# Builds the MorphHealth release APK with the values from ENVIRONMENT.json.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

read_env() {
  python3 -c "import json,sys; print(json.load(open('$ROOT/ENVIRONMENT.json'))$1)"
}

if [ -z "${JAVA_HOME:-}" ] || [ ! -x "$JAVA_HOME/bin/java" ]; then
  CONFIG_JAVA="$(read_env "['toolchain']['jdk_used_by_flutter_gradle']['java_binary']")"
  if [ -x "$CONFIG_JAVA" ]; then
    export JAVA_HOME="$(dirname "$(dirname "$CONFIG_JAVA")")"
  else
    export JAVA_HOME="$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")"
  fi
fi
export PATH="$JAVA_HOME/bin:$PATH"
CONFIG_SDK="$(read_env "['toolchain']['android_sdk_path']")"
if [ -d "$CONFIG_SDK" ]; then
  export ANDROID_SDK_ROOT="$CONFIG_SDK"
  export ANDROID_HOME="$CONFIG_SDK"
fi

FOOD_BASE="$(read_env "['food_api_base_url']")"
FOOD_UA="$(read_env "['food_api_user_agent']")"

mkdir -p artifacts
cd app
flutter pub get
flutter build apk --release \
  --dart-define="MH_FOOD_BASE_URL=$FOOD_BASE" \
  --dart-define="MH_FOOD_USER_AGENT=$FOOD_UA"
cd "$ROOT"
cp app/build/app/outputs/flutter-apk/app-release.apk artifacts/morphhealth.apk
ls -lh artifacts/morphhealth.apk
