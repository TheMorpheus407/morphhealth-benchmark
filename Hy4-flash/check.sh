#!/usr/bin/env bash
# Static analysis, unit tests, maintenance-access smoke test and APK checks.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT/app"
dart analyze
flutter test
cd "$ROOT"

TMP="$(mktemp -d /tmp/opencode/mhcheck.XXXXXX)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/data"
BASE="$(python3 -c "import json;print(json.load(open('$ROOT/ENVIRONMENT.json'))['food_api_base_url'])")"
UA="$(python3 -c "import json;print(json.load(open('$ROOT/ENVIRONMENT.json'))['food_api_user_agent'])")"

python3 - "$TMP/requests.jsonl" <<'PY'
import json,sys
with open(sys.argv[1],'w') as f:
    def send(i,op,**kw):
        f.write(json.dumps({'request_id':str(i),'op':op,**kw})+'\n')
    send(1,'describe')
    send(2,'portable.export',ack_plaintext=True)
PY

./mh --data-dir "$TMP/data" --key-file "$TMP/key.bin" \
  < "$TMP/requests.jsonl" > "$TMP/answers.jsonl"

python3 - "$TMP/answers.jsonl" "$TMP/seed.jsonl" <<'PY'
import json,sys
answers=[json.loads(l) for l in open(sys.argv[1])]
assert len(answers)==2 and all(a['ok'] for a in answers)
doc=answers[0]['data']['example_document']
assert doc['format']=='morphhealth.portable'
with open(sys.argv[2],'w') as f:
    f.write(json.dumps({'request_id':'3','op':'portable.import','document':doc,'confirm_replace':True})+'\n')
    f.write(json.dumps({'request_id':'4','op':'nutrition.day','date':'2026-09-23'})+'\n')
    f.write(json.dumps({'request_id':'5','op':'cycle.forecast','on':'2026-09-20'})+'\n')
PY

./mh --data-dir "$TMP/data" --key-file "$TMP/key.bin" \
  --food-base-url "$BASE" --food-user-agent "$UA" \
  < "$TMP/seed.jsonl" >> "$TMP/answers.jsonl"

python3 - "$BASE" "$UA" "$TMP/answers.jsonl" "$TMP/online.jsonl" <<'PY'
import json,sys
base,ua,src,dst=sys.argv[1:]
with open(dst,'w') as f:
    f.write(json.dumps({'request_id':'6','op':'food.search','q':'milch','page':1})+'\n')
    f.write(json.dumps({'request_id':'7','op':'food.lookup','barcode':'4056489126669'})+'\n')
PY

./mh --data-dir "$TMP/data" --key-file "$TMP/key.bin" \
  --food-base-url "$BASE" --food-user-agent "$UA" \
  < "$TMP/online.jsonl" >> "$TMP/answers.jsonl"

python3 - "$TMP/answers.jsonl" <<'PY'
import json,sys
answers={a['request_id']:a for a in (json.loads(l) for l in open(sys.argv[1]))}
for key in ['1','2','3','4','5','6','7']:
    assert answers[key]['ok'], (key, answers[key].get('error'))
day=answers['4']['data']
assert day['water_ml']==250
assert day['totals']['kcal']>0
forecast=answers['5']['data']
assert forecast['predicted_start'] is not None
assert forecast['average_cycle_days']>0
search=answers['6']['data']
assert search['count']>0 and search['products']
lookup=answers['7']['data']
assert lookup['found'] and lookup['product']['name']
print('CLI smoke test OK')
PY

if [ -f artifacts/morphhealth.apk ]; then
  AAPT="$(python3 -c "import json;print(json.load(open('$ROOT/ENVIRONMENT.json'))['toolchain']['android_sdk_path'])")/build-tools/$(python3 -c "import json;print(json.load(open('$ROOT/ENVIRONMENT.json'))['toolchain']['android_build_tools'])")/aapt"
  "$AAPT" dump badging artifacts/morphhealth.apk | python3 -c '
import sys
text=sys.stdin.read()
assert "package: name=\x27de.themorpheus.morphhealth.local\x27" in text, text[:300]
assert "x86_64" in text, "no x86_64 ABI"
print("APK package and ABI OK")'
else
  echo "artifacts/morphhealth.apk fehlt (build.sh zuerst ausführen)" >&2
fi
