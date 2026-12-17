#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
(
  cd app
  flutter pub get --enforce-lockfile
  flutter analyze --no-pub
  flutter test --no-pub --reporter expanded
)
python3 tests/cli.py --large "$@"
# Flutter initializes local.properties and the Gradle wrapper on a new checkout.
if [[ ! -x app/android/gradlew || ! -f app/android/local.properties ]]; then
  ./build.sh
fi
(cd app/android && ./gradlew :app:testReleaseUnitTest)
