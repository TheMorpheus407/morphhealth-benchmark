#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$root"
mkdir -p .local/tmp .local/xdg-cache .local/xdg-config .local/xdg-data
export CI=true FLUTTER_SUPPRESS_ANALYTICS=true DART_SUPPRESS_ANALYTICS=true
export PUB_CACHE="$root/.local/pub-cache" TMPDIR="$root/.local/tmp"
export XDG_CACHE_HOME="$root/.local/xdg-cache" XDG_CONFIG_HOME="$root/.local/xdg-config"
export XDG_DATA_HOME="$root/.local/xdg-data"
cd app
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib bin test
flutter analyze --no-pub
flutter test --no-pub
