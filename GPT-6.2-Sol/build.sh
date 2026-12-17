#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$root"
umask 077
mkdir -p .local/tmp .local/xdg-cache .local/xdg-config .local/xdg-data .local/android artifacts
export CI=true FLUTTER_SUPPRESS_ANALYTICS=true DART_SUPPRESS_ANALYTICS=true
export PUB_CACHE="$root/.local/pub-cache"
export GRADLE_USER_HOME="$root/.local/gradle"
export TMPDIR="$root/.local/tmp" XDG_CACHE_HOME="$root/.local/xdg-cache"
export XDG_CONFIG_HOME="$root/.local/xdg-config" XDG_DATA_HOME="$root/.local/xdg-data"
export ANDROID_USER_HOME="$root/.local/android"
food_base="${MH_FOOD_BASE_URL:-$(python3 -c 'import json; print(json.load(open("ENVIRONMENT.json"))["food_api_base_url"])')}"
food_agent="${MH_FOOD_USER_AGENT:-$(python3 -c 'import json; print(json.load(open("ENVIRONMENT.json"))["food_api_user_agent"])')}"
if [[ ! -f .local/morphhealth-release.p12 ]]; then
  keytool -genkeypair -alias morphhealth -keyalg RSA -keysize 3072 -validity 10000 \
    -storetype PKCS12 -keystore .local/morphhealth-release.p12 -storepass public-test-only \
    -dname 'CN=MorphHealth Local Release'
fi
cd app
flutter pub get --enforce-lockfile
flutter build apk --no-pub --release --target-platform android-x64,android-arm64 \
  --dart-define="FOOD_BASE_URL=$food_base" --dart-define="FOOD_USER_AGENT=$food_agent"
install -m 0644 build/app/outputs/flutter-apk/app-release.apk "$root/artifacts/morphhealth.apk"
