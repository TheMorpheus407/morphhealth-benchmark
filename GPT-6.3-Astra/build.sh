#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
base=$(python3 -c 'import json; print(json.load(open("ENVIRONMENT.json"))["food_api_base_url"])')
agent=$(python3 -c 'import json; print(json.load(open("ENVIRONMENT.json"))["food_api_user_agent"])')
mkdir -p artifacts
cd app
flutter pub get --enforce-lockfile
flutter build apk --no-pub --release --target-platform android-x64,android-arm64 \
  --dart-define="FOOD_BASE=${FOOD_BASE:-$base}" --dart-define="FOOD_AGENT=${FOOD_AGENT:-$agent}"
install -m 644 build/app/outputs/flutter-apk/app-release.apk ../artifacts/morphhealth.apk
