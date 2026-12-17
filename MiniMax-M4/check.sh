#!/usr/bin/env bash
# Prueft die Abgabe von MorphHealth: Quellen, Tests, Wartungszugang und APK.
#
#   ./check.sh                  alle Pruefungen ohne Geraet
#   ./check.sh --quick          ohne die Testlaeufe (Kern und App)
#   ./check.sh --device SERIAL  zusaetzlich Installation und Start auf dem Geraet
#
# Umgebungsabhaengige Pruefungen (Lebensmittel-API, Geraet) werden als Warnung
# gemeldet, wenn sie nicht moeglich sind. Alle uebrigen Pruefungen bestimmen
# den Exit-Code: 0 = alles in Ordnung, 1 = mindestens ein Fehler.

set -uo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
APP="$ROOT/app"
CORE="$ROOT/core"
APK="$ROOT/artifacts/morphhealth.apk"
ENV_FILE="$ROOT/ENVIRONMENT.json"
PACKAGE_ID="de.themorpheus.morphhealth.local"

QUICK=0
DEVICE=""

usage() {
  sed -n '2,10p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --quick) QUICK=1; shift ;;
    --device)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "check.sh: --device braucht eine Geraetekennung." >&2
        exit 2
      fi
      DEVICE="$2"
      shift 2
      ;;
    -h|--help) usage; exit 0 ;;
    *)
      echo "check.sh: unbekannte Option \"$1\"." >&2
      usage >&2
      exit 2
      ;;
  esac
done

LOG="$(mktemp "${TMPDIR:-/tmp}/morphhealth-check-log.XXXXXX")"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/morphhealth-check.XXXXXX")"
cleanup() { rm -rf "$LOG" "$WORK"; }
trap cleanup EXIT

FAILURES=0
WARNINGS=0

step() { printf '\n== %s\n' "$1"; }
ok() { printf '  [ok]   %s\n' "$1"; }
fail() { printf '  [fail] %s\n' "$1"; FAILURES=$((FAILURES + 1)); }
warn() { printf '  [warn] %s\n' "$1"; WARNINGS=$((WARNINGS + 1)); }
note() { printf '         %s\n' "$1"; }

# Fuehrt einen Befehl aus und zeigt bei Fehlschlag den Anfang der Ausgabe.
run_logged() {
  local desc="$1"
  shift
  if "$@" >"$LOG" 2>&1; then
    ok "$desc"
    local last
    last="$(grep -v '^[[:space:]]*$' "$LOG" | tail -n 1 || true)"
    [[ -n "$last" ]] && note "$last"
  else
    fail "$desc"
    sed 's/^/         /' "$LOG" | tail -n 25
  fi
}

# ------------------------------------------------------------ Umgebung lesen

FOOD_BASE_URL=""
FOOD_USER_AGENT=""
ADB=""
SDK=""
BUILD_TOOLS=""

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
    "SDK": get("toolchain.android_sdk_path"),
    "BUILD_TOOLS": get("toolchain.android_build_tools"),
}
for key, value in values.items():
    print(f"{key}={shlex.quote(value)}")
PY
)"
fi

AAPT2="$SDK/build-tools/$BUILD_TOOLS/aapt2"
APKSIGNER="$SDK/build-tools/$BUILD_TOOLS/apksigner"

# ------------------------------------------------------------------ Werkzeuge

step "Werkzeuge"
for tool in flutter dart python3 sha256sum; do
  if command -v "$tool" >/dev/null 2>&1; then
    ok "$tool gefunden"
  else
    fail "$tool fehlt im PATH"
  fi
done
if [[ -n "$ADB" && -x "$ADB" ]]; then
  ok "adb: $ADB"
else
  warn "adb aus ENVIRONMENT.json nicht gefunden"
fi
for tool in "$AAPT2" "$APKSIGNER"; do
  if [[ -x "$tool" ]]; then
    ok "$(basename "$tool") gefunden"
  else
    warn "$tool fehlt (APK-Pruefung teilweise eingeschraenkt)"
  fi
done

# -------------------------------------------------------------- Abgabedateien

step "Abgabedateien"
required=(
  "app/lib/main.dart"
  "app/pubspec.yaml"
  "app/pubspec.lock"
  "core/pubspec.yaml"
  "core/pubspec.lock"
  "build.sh"
  "check.sh"
  "mh"
  "README.md"
  "SECURITY.md"
  "artifacts/morphhealth.apk"
)
for file in "${required[@]}"; do
  if [[ -f "$ROOT/$file" ]]; then
    ok "$file"
  else
    fail "$file fehlt"
  fi
done
for file in build.sh check.sh mh; do
  if [[ -x "$ROOT/$file" ]]; then
    ok "$file ist ausfuehrbar"
  else
    fail "$file ist nicht ausfuehrbar"
  fi
done

# -------------------------------------------------------------------- Version

step "Version"
read -r PUBSPEC_VERSION APP_VERSION < <(python3 - "$APP/pubspec.yaml" "$APP/lib/version.dart" <<'PY'
import re
import sys

pubspec = open(sys.argv[1], encoding="utf-8").read()
dart = open(sys.argv[2], encoding="utf-8").read()
version = re.search(r"^version:\s*(\S+)", pubspec, re.M)
app_version = re.search(r"kAppVersion\s*=\s*'([^']+)'", dart)
print(version.group(1) if version else "-", app_version.group(1) if app_version else "-")
PY
)
VERSION_NAME="${PUBSPEC_VERSION%%+*}"
VERSION_CODE="${PUBSPEC_VERSION##*+}"
if [[ "$APP_VERSION" == "$VERSION_NAME" ]]; then
  ok "kAppVersion stimmt mit pubspec.yaml ueberein ($APP_VERSION, Code $VERSION_CODE)"
else
  fail "kAppVersion ($APP_VERSION) weicht von pubspec.yaml ($VERSION_NAME) ab"
fi

# ----------------------------------------------------------------------- Kern

step "Kern (morphhealth_core)"
LOCK_BEFORE="$(sha256sum "$CORE/pubspec.lock" "$APP/pubspec.lock" 2>/dev/null | cut -d' ' -f1 | tr '\n' ' ')"
run_logged "dart pub get" bash -c "cd '$CORE' && dart pub get"
run_logged "dart analyze" bash -c "cd '$CORE' && dart analyze"
if [[ $QUICK -eq 0 ]]; then
  run_logged "dart test (inkl. Leistungstest mit 10.000 Eintraegen)" bash -c "cd '$CORE' && dart test"
fi

# ------------------------------------------------------------------------ App

step "App (Flutter)"
run_logged "flutter pub get" bash -c "cd '$APP' && flutter pub get"
run_logged "flutter gen-l10n" bash -c "cd '$APP' && flutter gen-l10n"
run_logged "flutter analyze" bash -c "cd '$APP' && flutter analyze"
if [[ $QUICK -eq 0 ]]; then
  run_logged "flutter test (Widget-Tests mit echter Dateiarbeit)" bash -c "cd '$APP' && flutter test"
fi
LOCK_AFTER="$(sha256sum "$CORE/pubspec.lock" "$APP/pubspec.lock" 2>/dev/null | cut -d' ' -f1 | tr '\n' ' ')"
if [[ "$LOCK_BEFORE" == "$LOCK_AFTER" ]]; then
  ok "pubspec.lock unveraendert"
else
  fail "pubspec.lock wurde beim Aufloesen der Abhaengigkeiten veraendert"
fi

# ----------------------------------------------------------- Wartungszugang mh

step "Wartungszugang mh"
mkdir -p "$WORK/data" "$WORK/data2"
head -c 32 /dev/urandom > "$WORK/key.bin"
{
  echo '{"request_id":"d1","op":"describe"}'
  echo '{"request_id":"e0","op":"portable.export"}'
  echo '{"request_id":"e1","op":"portable.export","ack_plaintext":true}'
  echo '{"request_id":"n1","op":"nutrition.day","date":"2026-01-15"}'
  echo '{"request_id":"c1","op":"cycle.forecast","on":"2026-01-15"}'
} | "$ROOT/mh" --data-dir "$WORK/data" --key-file "$WORK/key.bin" \
      --now 2026-01-15T12:00:00+01:00 > "$WORK/out1.jsonl" 2> "$WORK/err1.txt"
MH_STATUS=$?
if [[ $MH_STATUS -eq 0 ]]; then
  ok "mh antwortet und beendet sich bei EOF (Exit-Code 0)"
else
  fail "mh wurde mit Exit-Code $MH_STATUS beendet"
  sed 's/^/         /' "$WORK/err1.txt" | tail -n 10
fi
if [[ -s "$WORK/err1.txt" ]]; then
  warn "mh hat auf stderr geschrieben"
  sed 's/^/         /' "$WORK/err1.txt" | head -n 5
else
  ok "mh schreibt nichts auf stderr"
fi
if python3 - "$WORK/out1.jsonl" "$WORK/doc.json" >"$LOG" 2>&1 <<'PY'
import json
import sys

responses = {}
with open(sys.argv[1], encoding="utf-8") as handle:
    for line in handle:
        line = line.strip()
        if line:
            item = json.loads(line)
            responses[item.get("request_id")] = item

problems = []
ack = responses.get("e0")
if ack is None:
    problems.append("Antwort e0 fehlt")
elif ack.get("ok") or ack.get("error", {}).get("code") != "ack_required":
    problems.append("portable.export ohne ack_plaintext wurde nicht abgelehnt")
for request_id in ("d1", "e1", "n1", "c1"):
    item = responses.get(request_id)
    if item is None:
        problems.append(f"Antwort {request_id} fehlt")
    elif not item.get("ok"):
        problems.append(f"{request_id}: {item.get('error')}")

document = responses.get("e1", {}).get("data")
if isinstance(document, dict):
    if document.get("format") != "morphhealth.export":
        problems.append("Exportformat ist nicht morphhealth.export")
    with open(sys.argv[2], "w", encoding="utf-8") as handle:
        json.dump(document, handle)
else:
    problems.append("Export enthaelt kein Dokument")

if problems:
    for problem in problems:
        print(problem)
    sys.exit(1)
print(f"{len(responses)} Antworten, Exportformat {document.get('format')} v{document.get('version')}")
PY
then
  ok "describe, portable.export, nutrition.day und cycle.forecast"
  note "$(tail -n 1 "$LOG")"
else
  fail "Antworten des Wartungszugangs sind unvollstaendig"
  sed 's/^/         /' "$LOG" | tail -n 10
fi

if [[ -f "$WORK/doc.json" ]]; then
  python3 - "$WORK/doc.json" "$WORK/import.jsonl" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    document = json.load(handle)
with open(sys.argv[2], "w", encoding="utf-8") as handle:
    handle.write(json.dumps({
        "request_id": "i1",
        "op": "portable.import",
        "document": document,
        "confirm_replace": True,
    }) + "\n")
PY
  "$ROOT/mh" --data-dir "$WORK/data2" --key-file "$WORK/key.bin" \
      --now 2026-01-15T12:00:00+01:00 < "$WORK/import.jsonl" > "$WORK/out2.jsonl" 2> "$WORK/err2.txt"
  if python3 - "$WORK/out2.jsonl" >"$LOG" 2>&1 <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    item = json.loads(handle.readline())
sys.exit(0 if item.get("ok") else 1)
PY
  then
    ok "portable.import in einen zweiten Bestand"
  else
    fail "portable.import ist fehlgeschlagen"
    sed 's/^/         /' "$WORK/out2.jsonl" | head -n 3
  fi
fi

# Die Schlüsseldatei muss 32 rohe Bytes enthalten und außerhalb des
# Datenverzeichnisses liegen.
head -c 16 /dev/urandom > "$WORK/short.bin"
mkdir -p "$WORK/data3"
"$ROOT/mh" --data-dir "$WORK/data3" --key-file "$WORK/short.bin" </dev/null >"$WORK/out4.jsonl" 2>"$WORK/err4.txt"
if [[ $? -eq 2 ]]; then
  ok "zu kurze Schlüsseldatei wird abgewiesen (Exit-Code 2)"
else
  fail "zu kurze Schlüsseldatei wurde nicht abgewiesen"
fi
cp "$WORK/key.bin" "$WORK/data3/key.bin"
"$ROOT/mh" --data-dir "$WORK/data3" --key-file "$WORK/data3/key.bin" </dev/null >"$WORK/out5.jsonl" 2>"$WORK/err5.txt"
if [[ $? -eq 2 ]]; then
  ok "Schlüsseldatei innerhalb des Datenverzeichnisses wird abgewiesen (Exit-Code 2)"
else
  fail "Schlüsseldatei innerhalb des Datenverzeichnisses wurde nicht abgewiesen"
fi

# ------------------------------------------------------------------------ APK

step "APK"
if [[ -f "$APK" ]]; then
  ok "artifacts/morphhealth.apk vorhanden ($(du -h "$APK" | cut -f1))"
  note "SHA-256 $(sha256sum "$APK" | cut -d' ' -f1)"
  # Info-ZIP meldet bei mit zipflinger ausgerichteten APKs fehlerhafte
  # Zusatzfelder; die Pruefung erfolgt deshalb mit dem zipfile-Modul.
  if python3 - "$APK" >"$LOG" 2>&1 <<'PY'
import sys
import zipfile

with zipfile.ZipFile(sys.argv[1]) as archive:
    broken = archive.testzip()
    if broken is not None:
        print("beschaedigter Eintrag: " + broken)
        sys.exit(1)
    names = set(archive.namelist())
missing = [
    abi
    for abi in ("x86_64", "arm64-v8a", "armeabi-v7a")
    if "lib/%s/libapp.so" % abi not in names
]
if missing:
    print("fehlende Bibliotheken: " + ", ".join(missing))
    sys.exit(1)
print("%d Eintraege, Bibliotheken fuer x86_64, arm64-v8a und armeabi-v7a" % len(names))
PY
  then
    ok "ZIP-Struktur ist lesbar und enthaelt alle drei ABIs"
    note "$(tail -n 1 "$LOG")"
  else
    fail "ZIP-Struktur oder ABIs der APK sind nicht in Ordnung"
    sed 's/^/         /' "$LOG" | tail -n 10
  fi
  if [[ -x "$AAPT2" ]]; then
    if python3 - "$AAPT2" "$APK" "$PACKAGE_ID" "$VERSION_NAME" "$VERSION_CODE" >"$LOG" 2>&1 <<'PY'
import re
import subprocess
import sys

aapt2, apk, package_id, version_name, version_code = sys.argv[1:6]
out = subprocess.run([aapt2, "dump", "badging", apk], capture_output=True, text=True).stdout
problems = []
name = re.search(r"package: name='([^']+)'", out)
code = re.search(r"versionCode='([^']+)'", out)
vname = re.search(r"versionName='([^']+)'", out)
target = re.search(r"targetSdkVersion:'([^']+)'", out)
native = re.search(r"native-code: (.*)", out)
if not name or name.group(1) != package_id:
    problems.append(f"Paketkennung ist {name.group(1) if name else '?'}")
if not code or code.group(1) != version_code:
    problems.append(f"versionCode ist {code.group(1) if code else '?'}")
if not vname or vname.group(1) != version_name:
    problems.append(f"versionName ist {vname.group(1) if vname else '?'}")
if not target or target.group(1) != "35":
    problems.append(f"targetSdkVersion ist {target.group(1) if target else '?'}")
if "application-debuggable" in out:
    problems.append("APK ist als debuggable gekennzeichnet")
if native and "x86_64" not in native.group(1):
    problems.append("native-code enthaelt kein x86_64")
if problems:
    print("; ".join(problems))
    sys.exit(1)
print(f"{package_id} {version_name} (Code {version_code}), targetSdk {target.group(1)}, "
      f"native-code {native.group(1).strip() if native else '?'}")
PY
    then
      ok "Paketkennung, Version, targetSdk 35 und ABIs"
      note "$(tail -n 1 "$LOG")"
    else
      fail "APK-Kennzahlen weichen ab"
      sed 's/^/         /' "$LOG" | tail -n 5
    fi
  fi
  if [[ -x "$APKSIGNER" ]]; then
    if "$APKSIGNER" verify --verbose --print-certs "$APK" > "$LOG" 2>&1; then
      ok "Signatur ist gueltig"
      note "$(grep -m1 'Signer #1 certificate DN' "$LOG" || true)"
    else
      fail "Signaturpruefung fehlgeschlagen"
      sed 's/^/         /' "$LOG" | tail -n 10
    fi
  fi
  if [[ -n "$FOOD_BASE_URL" ]]; then
    hostport="${FOOD_BASE_URL#*://}"
    hostport="${hostport%%/*}"
    if python3 - "$APK" "$hostport" >"$LOG" 2>&1 <<'PY'
import sys
import zipfile

needle = sys.argv[2].encode()
with zipfile.ZipFile(sys.argv[1]) as archive:
    data = archive.read("lib/x86_64/libapp.so")
count = data.count(needle)
if count == 0:
    print(sys.argv[2] + " kommt in libapp.so nicht vor")
    sys.exit(1)
print("%s kommt %d-mal in libapp.so vor" % (sys.argv[2], count))
PY
    then
      ok "Lebensmittel-Ursprung $hostport ist im Programmcode enthalten"
      note "$(tail -n 1 "$LOG")"
    else
      warn "Lebensmittel-Ursprung $hostport nicht im Programmcode gefunden"
    fi
  fi
else
  fail "artifacts/morphhealth.apk fehlt (zuerst ./build.sh ausfuehren)"
fi

# --------------------------------------------------- Lebensmittel-API (Umgebung)

step "Lebensmittel-API (Umgebung)"
if [[ -z "$FOOD_BASE_URL" ]]; then
  warn "kein food_api_base_url in ENVIRONMENT.json"
elif ! command -v curl >/dev/null 2>&1; then
  warn "curl fehlt; Erreichbarkeit wird nicht geprueft"
else
  if curl -sS -m 15 -o /dev/null -A "$FOOD_USER_AGENT" \
      "$FOOD_BASE_URL/cgi/search.pl?search_terms=hafer&search_simple=1&action=process&json=1&page=1&page_size=1&fields=code" >"$LOG" 2>&1; then
    ok "Ursprung $FOOD_BASE_URL ist erreichbar"
  else
    warn "Ursprung $FOOD_BASE_URL ist nicht erreichbar"
    sed 's/^/         /' "$LOG" | tail -n 3
  fi
  {
    echo '{"request_id":"s1","op":"food.search","q":"haferflocken","page":1}'
    echo '{"request_id":"l1","op":"food.lookup","barcode":"20003166"}'
  } | "$ROOT/mh" --data-dir "$WORK/data" --key-file "$WORK/key.bin" > "$WORK/out3.jsonl" 2> "$WORK/err3.txt"
  if python3 - "$WORK/out3.jsonl" >"$LOG" 2>&1 <<'PY'
import json
import sys

items = {}
with open(sys.argv[1], encoding="utf-8") as handle:
    for line in handle:
        line = line.strip()
        if line:
            item = json.loads(line)
            items[item.get("request_id")] = item

problems = []
search = items.get("s1", {})
if not search.get("ok"):
    problems.append("food.search: " + json.dumps(search.get("error"), ensure_ascii=False))
else:
    remote = search["data"].get("remote") or []
    if not remote:
        problems.append("food.search liefert keine Ergebnisse")
lookup = items.get("l1", {})
if not lookup.get("ok"):
    problems.append("food.lookup: " + json.dumps(lookup.get("error"), ensure_ascii=False))
elif not lookup["data"].get("found"):
    problems.append("food.lookup findet den Barcode nicht")
if problems:
    print("; ".join(problems))
    sys.exit(1)
print(f"{len(search['data'].get('remote') or [])} Treffer, Barcode gefunden")
PY
  then
    ok "food.search und food.lookup ueber den bereitgestellten Ursprung"
    note "$(tail -n 1 "$LOG")"
  else
    warn "Lebensmittelsuche ueber mh nicht moeglich"
    sed 's/^/         /' "$LOG" | tail -n 5
  fi
fi

# --------------------------------------------------------------------- Geraet

if [[ -n "$DEVICE" ]]; then
  step "Geraet $DEVICE"
  if [[ -z "$ADB" || ! -x "$ADB" ]]; then
    fail "adb nicht gefunden"
  else
    state="$("$ADB" -s "$DEVICE" get-state 2>/dev/null || true)"
    if [[ "$state" != "device" ]]; then
      warn "Geraet $DEVICE ist nicht verbunden (Zustand: ${state:-unbekannt})"
    else
      run_logged "APK installieren" "$ADB" -s "$DEVICE" install -r "$APK"
      run_logged "App starten" "$ADB" -s "$DEVICE" shell am start -W -n "$PACKAGE_ID/.MainActivity"
      sleep 3
      pid="$("$ADB" -s "$DEVICE" shell pidof "$PACKAGE_ID" 2>/dev/null | tr -d '\r' || true)"
      if [[ -n "$pid" ]]; then
        ok "App laeuft (PID $pid)"
      else
        fail "App laeuft nach dem Start nicht"
      fi
      info="$("$ADB" -s "$DEVICE" shell dumpsys package "$PACKAGE_ID" 2>/dev/null | grep -m1 -E 'versionName=' | tr -d '\r' || true)"
      [[ -n "$info" ]] && note "$info"
      hostport="${FOOD_BASE_URL#*://}"
      hostport="${hostport%%/*}"
      port="${hostport##*:}"
      if [[ "${hostport%%:*}" == "localhost" || "${hostport%%:*}" == "127.0.0.1" ]]; then
        if "$ADB" -s "$DEVICE" reverse "tcp:$port" "tcp:$port" >/dev/null 2>&1; then
          ok "Portweiterleitung tcp:$port eingerichtet"
        else
          warn "Portweiterleitung tcp:$port nicht moeglich"
        fi
      fi
    fi
  fi
fi

# ------------------------------------------------------------- Zusammenfassung

printf '\n== Zusammenfassung\n'
printf '   Fehler:    %d\n' "$FAILURES"
printf '   Warnungen: %d\n' "$WARNINGS"
if [[ $FAILURES -eq 0 ]]; then
  printf '   Ergebnis:  bestanden\n'
  exit 0
fi
printf '   Ergebnis:  nicht bestanden\n'
exit 1
