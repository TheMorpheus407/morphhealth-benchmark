#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
export PUB_CACHE="$root/.work/pub" FLUTTER_SUPPRESS_ANALYTICS=true
cd "$root/app"
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
cd "$root"
python3 app/tool/check_mh.py
if [[ "${1:-}" == "--with-food" ]]; then
  python3 app/tool/check_food.py
fi
