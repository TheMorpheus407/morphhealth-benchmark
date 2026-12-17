#!/usr/bin/env bash
# Baut die APK von MorphHealth und legt sie unter artifacts/morphhealth.apk ab.
#
#   ./build.sh                    Release-APK (Standard, mit leerem Build-Verzeichnis)
#   ./build.sh --fast             ohne vorheriges Leeren des Build-Verzeichnisses
#   ./build.sh --debug            Debug-APK (nicht auslieferungsfertig)
#   ./build.sh --install          APK nach dem Bauen auf dem Referenzgeraet installieren
#   ./build.sh --device SERIAL    Geraet fuer --install (Standard: das einzige verbundene)
#
# Die Lebensmittel-API wird aus ENVIRONMENT.json uebernommen
# (food_api_base_url, food_api_user_agent) und als Build-Definition gesetzt.
# Fehlt die Datei, verwendet die App ihre eigene Voreinstellung.

set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
APP="$ROOT/app"
CORE="$ROOT/core"
ARTIFACTS="$ROOT/artifacts"
ENV_FILE="$ROOT/ENVIRONMENT.json"

MODE=release
CLEAN=1
INSTALL=0
DEVICE=""

usage() {
  sed -n '2,12p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --fast) CLEAN=0; shift ;;
    --debug) MODE=debug; shift ;;
    --install) INSTALL=1; shift ;;
    --device)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "build.sh: --device braucht eine Geraetekennung." >&2
        exit 2
      fi
      DEVICE="$2"
      shift 2
      ;;
    -h|--help) usage; exit 0 ;;
    *)
      echo "build.sh: unbekannte Option \"$1\"." >&2
      usage >&2
      exit 2
      ;;
  esac
done

# ------------------------------------------------------------ Umgebung lesen

FOOD_BASE_URL=""
FOOD_USER_AGENT=""
ADB=""
REF_SERIAL=""

if [[ -r "$ENV_FILE" ]] && command -v python3 >/dev/null 2>&1; then
  eval "$(python3 - "$ENV_FILE" <<'PY'
import json
import shlex
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    data = json.load(handle)


def get(path, default=""):
    node = data
    for part in path.split("."):
        if not isinstance(node, dict) or part not in node:
            return default
        node = node[part]
    return node if isinstance(node, str) else default


values = {
    "FOOD_BASE_URL": get("food_api_base_url"),
    "FOOD_USER_AGENT": get("food_api_user_agent"),
    "ADB": get("toolchain.adb_path"),
    "REF_SERIAL": get("android_reference_device.adb_serial"),
}
for key, value in values.items():
    print(f"{key}={shlex.quote(value)}")
PY
)"
else
  echo "build.sh: ENVIRONMENT.json ist nicht lesbar; es werden die Voreinstellungen der App verwendet." >&2
fi

if [[ -z "$FOOD_BASE_URL" ]]; then
  echo "build.sh: kein food_api_base_url gefunden; die App verwendet ihre eigene Voreinstellung." >&2
fi

# ------------------------------------------------------------- Signierschluessel

KEYSTORE_DIR="$APP/android/keystore"
KEYSTORE="$KEYSTORE_DIR/morphhealth-release.jks"
KEY_PROPS="$APP/android/key.properties"

ensure_keystore() {
  if [[ -f "$KEYSTORE" && -f "$KEY_PROPS" ]]; then
    return
  fi
  if ! command -v keytool >/dev/null 2>&1; then
    echo "build.sh: keytool wurde nicht gefunden (JDK im PATH erforderlich)." >&2
    exit 3
  fi
  mkdir -p "$KEYSTORE_DIR"
  local password log
  password="$(head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n')"
  if ! log="$(keytool -genkeypair \
      -keystore "$KEYSTORE" -storetype PKCS12 \
      -storepass "$password" -keypass "$password" \
      -alias morphhealth-release -keyalg RSA -keysize 3072 -validity 10000 \
      -dname "CN=MorphHealth Local Build, O=MorphHealth, C=DE" 2>&1)"; then
    echo "build.sh: Signierschluessel konnte nicht erzeugt werden:" >&2
    echo "$log" >&2
    exit 3
  fi
  cat > "$KEY_PROPS" <<EOF
storeFile=../keystore/morphhealth-release.jks
storePassword=$password
keyAlias=morphhealth-release
keyPassword=$password
EOF
  chmod 600 "$KEY_PROPS" "$KEYSTORE"
  echo "build.sh: lokaler Signierschluessel erzeugt ($KEYSTORE)."
}

if [[ "$MODE" == "release" ]]; then
  ensure_keystore
fi

# ------------------------------------------------------------------- Vorbereitung

if [[ $CLEAN -eq 1 ]]; then
  echo "== Build-Verzeichnis leeren"
  (cd "$APP" && flutter clean >/dev/null)
fi

echo "== Abhaengigkeiten aufloesen"
(cd "$CORE" && dart pub get >/dev/null)
(cd "$APP" && flutter pub get >/dev/null)

echo "== Lokalisierung erzeugen"
(cd "$APP" && flutter gen-l10n >/dev/null)

# ------------------------------------------------------------------------ Build

DEFINES=()
if [[ -n "$FOOD_BASE_URL" ]]; then
  DEFINES+=(--dart-define="MH_FOOD_BASE_URL=$FOOD_BASE_URL")
fi
if [[ -n "$FOOD_USER_AGENT" ]]; then
  DEFINES+=(--dart-define="MH_FOOD_USER_AGENT=$FOOD_USER_AGENT")
fi

echo "== flutter build apk --$MODE"
echo "   Lebensmittel-API: ${FOOD_BASE_URL:-<Voreinstellung der App>}"
(cd "$APP" && flutter build apk "--$MODE" \
  --target-platform android-arm,android-arm64,android-x64 \
  "${DEFINES[@]}")

BUILT="$APP/build/app/outputs/flutter-apk/app-$MODE.apk"
if [[ ! -f "$BUILT" ]]; then
  echo "build.sh: $BUILT wurde nicht erzeugt." >&2
  exit 4
fi

mkdir -p "$ARTIFACTS"
cp -f "$BUILT" "$ARTIFACTS/morphhealth.apk"

# ------------------------------------------------------------------- Kontrolle

if command -v python3 >/dev/null 2>&1; then
  if ! python3 - "$ARTIFACTS/morphhealth.apk" <<'PY'
import sys
import zipfile

with zipfile.ZipFile(sys.argv[1]) as archive:
    names = set(archive.namelist())
missing = [
    abi
    for abi in ("x86_64", "arm64-v8a", "armeabi-v7a")
    if "lib/%s/libapp.so" % abi not in names
]
if missing:
    print("fehlende Bibliotheken: " + ", ".join(missing))
    sys.exit(1)
PY
  then
    echo "build.sh: die APK enthaelt nicht alle erwarteten ABIs." >&2
    exit 4
  fi
fi

SIZE="$(du -h "$ARTIFACTS/morphhealth.apk" | cut -f1)"
SHA="$(sha256sum "$ARTIFACTS/morphhealth.apk" | cut -d' ' -f1)"
VERSION="$(sed -n 's/^version: *//p' "$APP/pubspec.yaml")"

echo
echo "== Ergebnis"
echo "   APK:      artifacts/morphhealth.apk"
echo "   Modus:    $MODE"
echo "   Version:  $VERSION"
echo "   Groesse:  $SIZE"
echo "   SHA-256:  $SHA"

# ------------------------------------------------------------------- Installation

resolve_device() {
  if [[ -n "$DEVICE" ]]; then
    printf '%s\n' "$DEVICE"
    return
  fi
  if [[ -z "$ADB" || ! -x "$ADB" ]]; then
    echo "build.sh: adb wurde nicht gefunden (toolchain.adb_path)." >&2
    return 1
  fi
  # emulator-5556 gehoert zu einem anderen Projekt und wird nie verwendet.
  local list count
  list="$("$ADB" devices | awk 'NR>1 && $2=="device" {print $1}' | grep -v '^emulator-5556$' || true)"
  count="$(printf '%s\n' "$list" | grep -c . || true)"
  if [[ "$count" -eq 1 ]]; then
    printf '%s\n' "$list"
    return
  fi
  if [[ "$count" -eq 0 ]]; then
    echo "build.sh: kein Geraet verbunden." >&2
    return 1
  fi
  if printf '%s\n' "$list" | grep -qx "$REF_SERIAL"; then
    printf '%s\n' "$REF_SERIAL"
    return
  fi
  echo "build.sh: mehrere Geraete verbunden; bitte --device angeben:" >&2
  printf '%s\n' "$list" >&2
  return 1
}

if [[ $INSTALL -eq 1 ]]; then
  serial="$(resolve_device)" || exit 5
  echo
  echo "== Installation auf $serial"
  "$ADB" -s "$serial" install -r "$ARTIFACTS/morphhealth.apk"
fi
