#!/bin/bash
# Statische Analyse, Tests und Einheitstests für die produktive Logik.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/app"

echo "check.sh: flutter analyze"
ANALYZE_JSON=$(flutter analyze --no-pub 2>&1 || true)
ANALYZE_EXIT=$?
echo "$ANALYZE_JSON" | tail -5

if echo "$ANALYZE_JSON" | grep -qE "^  error"; then
  echo "check.sh: FEHLGESCHLAGEN - Analysen-Fehler gefunden"
  exit 1
fi

echo "check.sh: flutter test"
timeout 600 flutter test

echo "check.sh: bin/mh.dart Analyse"
dart analyze bin/mh.dart

echo "check.sh: alle Prüfungen OK"
