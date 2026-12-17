#!/usr/bin/env bash
# Schneller manueller Durchlauf des Wartungszugangs.
set -uo pipefail
ROOT=/home/candidate/workspace
WORK=$(mktemp -d /tmp/mh_try.XXXXXX)
DATA="$WORK/data"
KEY="$WORK/key.bin"
mkdir -p "$DATA"
head -c 32 /dev/urandom > "$KEY"

{
  echo '{"request_id":"d1","op":"describe"}'
  echo '{"request_id":"e1","op":"portable.export"}'
  echo '{"request_id":"e2","op":"portable.export","ack_plaintext":true}'
  echo '{"request_id":"n1","op":"nutrition.day","date":"2026-12-03"}'
  echo '{"request_id":"c1","op":"cycle.forecast","on":"2026-12-03"}'
  echo '{"request_id":"s1","op":"food.search","q":"haferflocken","page":1}'
  echo '{"request_id":"l1","op":"food.lookup","barcode":"20003166"}'
  echo '{"request_id":"x1","op":"gibtsnicht"}'
  echo 'kein json'
} | (cd "$ROOT/core" && dart run bin/mh.dart \
      --data-dir "$DATA" --key-file "$KEY" \
      --now 2026-12-03T17:18:00+01:00 \
      --food-base-url https://localhost:8788 \
      --food-user-agent "MorphHealth/1.0-rc3 (benchmark build)") > "$WORK/out.jsonl" 2> "$WORK/err.txt"
echo "exit=$?"
echo "--- stderr"
cat "$WORK/err.txt"
echo "--- stdout lines: $(wc -l < "$WORK/out.jsonl")"
python3 - "$WORK/out.jsonl" <<'PY'
import json, sys
for line in open(sys.argv[1]):
    line = line.strip()
    if not line:
        continue
    d = json.loads(line)
    rid = d.get("request_id")
    if d.get("ok"):
        data = d["data"]
        keys = list(data.keys())[:8]
        print(f"{rid}: ok keys={keys}")
    else:
        print(f"{rid}: ERROR {d['error']['code']}: {d['error']['message'][:120]}")
PY
echo "--- data dir"
ls -la "$DATA"
echo "WORK=$WORK"
