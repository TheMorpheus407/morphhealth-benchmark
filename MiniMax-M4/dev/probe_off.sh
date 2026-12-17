#!/usr/bin/env bash
# Probe des bereitgestellten Open-Food-Facts-Endpunkts (nur lesend).
UA="${MH_UA:-MorphHealth/1.0-rc3 (benchmark build)}"
B="${MH_BASE:-https://localhost:8788}"
out=/home/candidate/workspace/dev/probe_out
mkdir -p "$out"
curl -sS -m 20 -A "$UA" "$B/api/v3.6/product/20003166.json" -o "$out/full.json" -w "full %{http_code} %{size_download}\n"
python3 - "$out/full.json" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]))
p=d['product']
ks=sorted(p.keys())
print("n keys:", len(ks))
print("nutri-ish:", [k for k in ks if 'nutri' in k.lower() or 'vitamin' in k.lower() or 'energy' in k.lower()][:40])
print("ALL:", ks)
PY
for f in nutriments nutriment nutrition nutrition_data nutrients product_nutriments; do
  curl -sS -m 20 -A "$UA" "$B/api/v3.6/product/20003166.json?fields=code,$f" -o "$out/proj.json" -w "$f %{http_code} " 
  python3 -c "import json,sys;d=json.load(open(sys.argv[1]));print(sorted(d.get('product',{}).keys()))" "$out/proj.json"
done
