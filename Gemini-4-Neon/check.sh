#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$ROOT_DIR/app"
ENV_JSON="$ROOT_DIR/ENVIRONMENT.json"

echo "==> 1/4 Static analysis (flutter analyze)"
cd "$APP_DIR"
flutter analyze --fatal-infos --fatal-warnings

echo "==> 2/4 Automated unit, crypto, cycle, nutrition, scale-10k & widget tests"
flutter test -r compact

echo "==> 3/4 Verifying built artifacts"
if [[ ! -x "$ROOT_DIR/mh" ]]; then
  echo "ERROR: $ROOT_DIR/mh is missing or not executable. Run ./build.sh first." >&2
  exit 1
fi
if [[ ! -f "$ROOT_DIR/artifacts/morphhealth.apk" ]]; then
  echo "ERROR: $ROOT_DIR/artifacts/morphhealth.apk is missing. Run ./build.sh first." >&2
  exit 1
fi

python3 - "$ROOT_DIR/artifacts/morphhealth.apk" <<'PY'
import sys, zipfile
apk = sys.argv[1]
with zipfile.ZipFile(apk) as z:
    names = set(z.namelist())
for req in ("lib/x86_64/libapp.so", "lib/x86_64/libflutter.so"):
    assert req in names, f"Missing {req} in {apk}!"
print("    APK x86_64 check OK")
PY

AAPT2="/home/morpheus/Android/Sdk/build-tools/36.1.0/aapt2"
if [[ -x "$AAPT2" ]]; then
  PKG_LINE="$("$AAPT2" dump badging "$ROOT_DIR/artifacts/morphhealth.apk" | grep "^package:" | head -n 1)"
  echo "    $PKG_LINE"
  if [[ "$PKG_LINE" != *"name='de.themorpheus.morphhealth.local'"* ]]; then
    echo "ERROR: Unexpected package ID in APK!" >&2
    exit 1
  fi
fi

echo "==> 4/4 Maintenance CLI (./mh) end-to-end protocol & encryption checks"
cd "$ROOT_DIR"
python3 - "$ROOT_DIR/mh" "$ENV_JSON" <<'PY'
import json, os, subprocess, sys, tempfile

mh_bin = sys.argv[1]
env_path = sys.argv[2]
food_args = []
if os.path.exists(env_path):
    env = json.load(open(env_path))
    if env.get("food_api_base_url"):
        food_args += ["--food-base-url", env["food_api_base_url"]]
    if env.get("food_api_user_agent"):
        food_args += ["--food-user-agent", env["food_api_user_agent"]]

with tempfile.TemporaryDirectory() as tmp:
    data_dir = os.path.join(tmp, "vault")
    key_file = os.path.join(tmp, "key.bin")
    wrong_key = os.path.join(tmp, "wrong.bin")
    with open(key_file, "wb") as f:
        f.write(os.urandom(32))
    with open(wrong_key, "wb") as f:
        f.write(os.urandom(32))

    cmd = [mh_bin, "--data-dir", data_dir, "--key-file", key_file, "--now", "2026-09-23T10:00:00+02:00"] + food_args
    p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)

    def rpc(req):
        p.stdin.write(json.dumps(req) + "\n")
        p.stdin.flush()
        line = p.stdout.readline()
        assert line, f"No response for {req['op']}; stderr={p.stderr.read()}"
        res = json.loads(line)
        assert res["request_id"] == req["request_id"], res
        return res

    r_desc = rpc({"request_id": "d1", "op": "describe"})
    assert r_desc["ok"], r_desc
    sample = r_desc["data"]["sample_document"]

    assert not rpc({"request_id": "e0", "op": "portable.export"})["ok"]
    assert not rpc({"request_id": "i0", "op": "portable.import", "document": sample})["ok"]

    r_imp = rpc({"request_id": "i1", "op": "portable.import", "document": sample, "confirm_replace": True})
    assert r_imp["ok"] and r_imp["data"]["replaced"], r_imp

    r_exp = rpc({"request_id": "e1", "op": "portable.export", "ack_plaintext": True})
    assert r_exp["ok"] and r_exp["data"]["format"] == "morphhealth.portable", r_exp

    r_day = rpc({"request_id": "n1", "op": "nutrition.day", "date": "2026-09-23"})
    assert r_day["ok"] and len(r_day["data"]["nutrients"]) == 31, r_day
    assert r_day["data"]["water_ml"] == 750
    assert r_day["data"]["caffeine_total_mg"] == 80.0

    r_cyc = rpc({"request_id": "c1", "op": "cycle.forecast", "on": "2026-09-23"})
    assert r_cyc["ok"] and r_cyc["data"]["used_personal_history"] is True, r_cyc

    r_lookup = rpc({"request_id": "l1", "op": "food.lookup", "barcode": "20003166"})
    assert r_lookup["ok"] and r_lookup["data"]["found"] is True, r_lookup
    assert r_lookup["data"]["product"]["nutrients_per_100"].get("calories_kcal", 0) > 300

    r_search = rpc({"request_id": "s1", "op": "food.search", "q": "haferflocken", "page": 1})
    assert r_search["ok"] and len(r_search["data"]["products"]) > 0, r_search

    p.stdin.close()
    assert p.wait(timeout=5) == 0, p.stderr.read()

    raw_vault = open(os.path.join(data_dir, "vault.enc"), "rb").read()
    assert raw_vault[:4] == b"MHV1"
    assert b"Haferflocken" not in raw_vault
    assert b"Kopfschmerzen" not in raw_vault

    bad = subprocess.run(
        [mh_bin, "--data-dir", data_dir, "--key-file", wrong_key],
        input='{"request_id":"x","op":"describe"}\n',
        capture_output=True, text=True,
    )
    assert bad.returncode != 0, "Expected non-zero exit for wrong key"
    print("    All 7 ./mh operations, encryption at rest, and wrong-key check OK")
PY

echo "==> All checks passed!"
